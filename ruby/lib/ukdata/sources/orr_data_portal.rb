# frozen_string_literal: true

module Ukdata
  module_function

  ORR_DATA_PORTAL_SOURCE_ID = 'orr-data-portal'
  ORR_DATA_API_BASE_URL = 'https://api.dataportal.orr.gov.uk'
  ORR_METADATA_PATH = '/api/metadata'
  ORR_REQUIRED_METADATA_COLUMNS = %w[
    theme table api_table_name description row_count last_updated
  ].freeze

  def build_orr_metadata_url
    "#{ORR_DATA_API_BASE_URL}#{ORR_METADATA_PATH}"
  end

  def orr_column_indexes(columns)
    indexes = {}
    columns.each_with_index do |column, index|
      if indexes.key?(column)
        raise UkSourceParseError.new(
          ORR_DATA_PORTAL_SOURCE_ID,
          "the metadata lists the column #{column.inspect} more than once"
        )
      end

      indexes[column] = index
    end
    indexes
  end

  def orr_required_text(value, column)
    text = value.nil? ? '' : value.to_s.strip
    if text.empty?
      raise UkSourceParseError.new(ORR_DATA_PORTAL_SOURCE_ID,
                                   "the metadata row has no #{column.inspect} value")
    end

    text
  end

  def orr_optional_text(value)
    text = value.nil? ? '' : value.to_s.strip
    text.empty? ? nil : text
  end

  def orr_optional_count(value)
    return nil if value.nil?

    if value.is_a?(Numeric)
      return value.to_i if value.to_i == value && value >= 0

      raise UkSourceParseError.new(ORR_DATA_PORTAL_SOURCE_ID,
                                   "the metadata wrote #{value.inspect} for row_count")
    end
    text = value.strip
    return nil if text.empty?
    unless /\A[0-9]+\z/.match?(text)
      raise UkSourceParseError.new(ORR_DATA_PORTAL_SOURCE_ID,
                                   "the metadata wrote #{value.inspect} for row_count")
    end

    Integer(text, 10)
  end

  def orr_row_values(source, row)
    row.each do |value|
      next if value.nil? || value.is_a?(String) || value.is_a?(Numeric)

      raise UkSourceParseError.new(source, 'the metadata row has an unsupported value')
    end
  end

  def orr_table_row(source, row, indexes)
    orr_row_values(source, row)
    {
      'theme' => orr_required_text(row[indexes['theme']], 'theme'),
      'table' => orr_required_text(row[indexes['table']], 'table'),
      'apiTableName' => orr_required_text(row[indexes['api_table_name']], 'api_table_name'),
      'description' => orr_required_text(row[indexes['description']], 'description'),
      'rowCount' => orr_optional_count(row[indexes['row_count']]),
      'lastUpdated' => orr_optional_text(row[indexes['last_updated']])
    }
  end

  def parse_orr_data_portal_catalogue(payload)
    source = ORR_DATA_PORTAL_SOURCE_ID
    data = need_hash(source, payload)
    status = need_int(source, data['statusCode'], 'statusCode')
    if status != 200
      raise UkSourceParseError.new(source, "the metadata response reported status #{status}")
    end

    columns = need_array(source, data['columnNames'], 'columnNames').map do |column|
      need_string(source, column, 'columnNames')
    end
    raise UkSourceParseError.new(source, 'the metadata has no columns') if columns.empty?

    indexes = orr_column_indexes(columns)
    ORR_REQUIRED_METADATA_COLUMNS.each do |required|
      next if indexes.key?(required)

      raise UkSourceParseError.new(source, "the metadata is missing the #{required.inspect} column")
    end
    tables = need_array(source, data['dataRows'], 'dataRows').map do |raw|
      row = need_array(source, raw, 'dataRows row')
      unless row.length == columns.length
        raise UkSourceParseError.new(
          source,
          "a metadata row has #{row.length} values for #{columns.length} columns"
        )
      end

      orr_table_row(source, row, indexes)
    end
    themes = tables.map { |table| table['theme'] }.uniq
    {
      'themeCount' => themes.length,
      'tableCount' => tables.length,
      'themes' => themes,
      'tables' => tables
    }
  end

  def fetch_orr_data_portal_catalogue(fetch_impl: nil)
    parse_orr_data_portal_catalogue(
      get_json(ORR_DATA_PORTAL_SOURCE_ID, build_orr_metadata_url,
               { 'accept' => 'application/json' }, fetch_impl: fetch_impl)
    )
  end
end
