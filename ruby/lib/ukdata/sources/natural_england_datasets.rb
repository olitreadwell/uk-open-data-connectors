# frozen_string_literal: true

module Ukdata
  module_function

  NATURAL_ENGLAND_DATASETS_SOURCE_ID = 'natural-england-datasets'
  NATURAL_ENGLAND_DATASETS_URL =
    'https://naturalengland-defra.opendata.arcgis.com/api/feed/dcat-us/1.1.json'
  DEFAULT_NEWEST_DATASET_LIMIT = 10
  NATURAL_ENGLAND_LICENCES = %w[
    ogl non-commercial-government-licence natural-england-terms
    creative-commons-attribution unstated other
  ].freeze

  def natural_plain_text(value)
    return '' if value.nil?

    without_scripts = value.gsub(%r{<(script|style)\b[^>]*>.*?</\1>}im, ' ')
    strip_markup(without_scripts)
  end

  def classify_natural_england_licence(value)
    text = natural_plain_text(value)
    lowered = text.downcase
    return 'unstated' if text.empty? || lowered == 'null'
    return 'ogl' if lowered.include?('open government licence')
    if lowered.include?('non-commercial government licence')
      return 'non-commercial-government-licence'
    end
    if lowered.include?('natural england') &&
       lowered.match?(/terms of use|maps and data|information and data/)
      return 'natural-england-terms'
    end
    if lowered.include?('creative commons') || lowered.include?('creativecommons.org/licenses/by/')
      return 'creative-commons-attribution'
    end

    'other'
  end

  def natural_item_id(identifier)
    return nil if identifier.nil?

    match = /[?&]id=([^&]+)/.match(identifier)
    match.nil? ? nil : URI::RFC2396_PARSER.unescape(match[1])
  end

  def natural_optional_string(source, value, label)
    value.nil? ? nil : need_string(source, value, label)
  end

  def natural_keywords(source, value)
    return [] if value.nil?

    need_array(source, value, 'keyword').each_with_object([]) do |keyword, keywords|
      next if keyword.nil?
      unless keyword.is_a?(String)
        raise UkSourceParseError.new(source, 'expected "keyword" to be text')
      end
      next if keyword.strip.empty?

      keywords << keyword
    end
  end

  def natural_distributions(source, value)
    return [] if value.nil?

    need_array(source, value, 'distribution').map do |raw|
      distribution = need_hash(source, raw)
      {
        'title' => natural_optional_string(source, distribution['title'], 'title') || '',
        'format' => natural_optional_string(source, distribution['format'], 'format') || '',
        'url' => natural_optional_string(source, distribution['accessURL'], 'accessURL') || ''
      }
    end
  end

  def natural_formats(distributions)
    formats = []
    distributions.each do |distribution|
      format = distribution['format']
      next if format.empty? || format == 'Web Page' || formats.include?(format)

      formats << format
    end
    formats
  end

  def natural_dataset(source, row)
    landing_page = need_string(source, row['landingPage'], 'landingPage')
    identifier = natural_optional_string(source, row['identifier'], 'identifier')
    licence_value = natural_optional_string(source, row['license'], 'license')
    licence_text = natural_plain_text(licence_value)
    distributions = natural_distributions(source, row['distribution'])
    publisher_value = row['publisher'].nil? ? {} : need_hash(source, row['publisher'])
    publisher_name =
      natural_optional_string(source, publisher_value['name'], 'publisher.name') || ''
    description = natural_plain_text(
      natural_optional_string(source, row['description'], 'description')
    )
    {
      'id' => identifier || landing_page,
      'itemId' => natural_item_id(identifier),
      'title' => need_string(source, row['title'], 'title'),
      'description' => description,
      'landingPage' => landing_page,
      'keywords' => natural_keywords(source, row['keyword']),
      'issued' => natural_optional_string(source, row['issued'], 'issued'),
      'modified' => natural_optional_string(source, row['modified'], 'modified'),
      'publisher' => publisher_name,
      'licence' => classify_natural_england_licence(licence_value),
      'licenceText' => licence_text.empty? || licence_text.downcase == 'null' ? nil : licence_text,
      'formats' => natural_formats(distributions),
      'distributions' => distributions
    }
  end

  def parse_natural_england_datasets(payload)
    source = NATURAL_ENGLAND_DATASETS_SOURCE_ID
    data = need_hash(source, payload)
    need_array(source, data['dataset'], 'dataset').filter_map do |raw|
      row = need_hash(source, raw)
      landing_page = need_string(source, row['landingPage'], 'landingPage')
      next unless landing_page.include?('/datasets/')

      natural_dataset(source, row)
    end
  end

  def natural_newest_sort(datasets)
    datasets.sort do |left, right|
      left_modified = left['modified']
      right_modified = right['modified']
      if left_modified.nil? && right_modified.nil?
        left['title'] <=> right['title']
      elsif left_modified.nil?
        1
      elsif right_modified.nil?
        -1
      else
        (right_modified <=> left_modified).nonzero? || (left['title'] <=> right['title'])
      end
    end
  end

  def summarize_natural_england_datasets(
    datasets, newest_dataset_limit: DEFAULT_NEWEST_DATASET_LIMIT
  )
    unless newest_dataset_limit.is_a?(Integer) && newest_dataset_limit.positive?
      raise ArgumentError,
            "newestDatasetLimit must be a positive whole number, got #{newest_dataset_limit}"
    end

    licence_counts = NATURAL_ENGLAND_LICENCES.to_h { |licence| [licence, 0] }
    format_counts = Hash.new(0)
    datasets.each do |dataset|
      licence_counts[dataset['licence']] += 1
      dataset['formats'].each { |format| format_counts[format] += 1 }
    end
    format_counts = format_counts.sort_by { |format, count| [-count, format] }
    format_counts = format_counts.map do |format, count|
      { 'format' => format, 'datasetCount' => count }
    end
    {
      'datasetCount' => datasets.length,
      'licenceCounts' => licence_counts,
      'formatCounts' => format_counts,
      'newestDatasets' => natural_newest_sort(datasets).first(newest_dataset_limit)
    }
  end

  def fetch_natural_england_datasets(fetch_impl: nil)
    parse_natural_england_datasets(
      get_json(NATURAL_ENGLAND_DATASETS_SOURCE_ID, NATURAL_ENGLAND_DATASETS_URL,
               { 'accept' => 'application/json' }, fetch_impl: fetch_impl)
    )
  end
end
