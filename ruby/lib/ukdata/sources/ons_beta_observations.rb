# frozen_string_literal: true

module Ukdata
  module_function

  ONS_BETA_OBSERVATIONS_SOURCE_ID = 'ons-beta-observations'
  ONS_BETA_API_BASE_URL = 'https://api.beta.ons.gov.uk/v1'
  DEFAULT_ONS_BETA_DATASET_ID = 'wellbeing-quarterly'
  DEFAULT_ONS_BETA_EDITION = 'time-series'
  DEFAULT_ONS_BETA_DIMENSIONS = {
    'time' => '*',
    'geography' => 'K02000001',
    'estimate' => 'good',
    'measureofwellbeing' => 'life-satisfaction',
    'seasonaladjustment' => 'non-seasonal-adjustment'
  }.freeze
  ONS_BETA_VERSION_HREF = %r{/datasets/([^/]+)/editions/([^/]+)/versions/(\d+)}

  def ons_beta_version_reference(href)
    match = ONS_BETA_VERSION_HREF.match(href)
    if match.nil?
      raise UkSourceParseError.new(
        ONS_BETA_OBSERVATIONS_SOURCE_ID,
        "could not read dataset, edition, and version from #{href}"
      )
    end

    {
      'datasetId' => URI::RFC2396_PARSER.unescape(match[1]),
      'edition' => URI::RFC2396_PARSER.unescape(match[2]),
      'version' => Integer(match[3], 10)
    }
  end

  def ons_beta_numeric_value(value)
    text = value.strip
    return nil if text.empty?

    number = Float(text)
    return nil unless number.finite?

    number == number.to_i ? number.to_i : number
  rescue ArgumentError
    nil
  end

  def require_ons_beta_path(name, value)
    trimmed = value.strip
    raise ArgumentError, "#{name} must not be empty" if trimmed.empty?

    trimmed
  end

  def escape_ons_beta_segment(value)
    URI.encode_www_form_component(value).gsub('+', '%20')
  end

  def build_ons_beta_observations_url(
    version:, dataset_id: DEFAULT_ONS_BETA_DATASET_ID,
    edition: DEFAULT_ONS_BETA_EDITION, dimensions: nil
  )
    dataset = require_ons_beta_path('datasetId', dataset_id)
    edition_name = require_ons_beta_path('edition', edition)
    unless version.is_a?(Integer) && version >= 1
      raise ArgumentError, "version must be a positive whole number, got #{version}"
    end

    wanted = dimensions || DEFAULT_ONS_BETA_DIMENSIONS
    params = wanted.map do |name, value|
      [require_ons_beta_path('dimension name', name),
       require_ons_beta_path('dimension value', value)]
    end
    path = "#{ONS_BETA_API_BASE_URL}/datasets/#{escape_ons_beta_segment(dataset)}" \
           "/editions/#{escape_ons_beta_segment(edition_name)}/versions/#{version}/observations"
    "#{path}?#{URI.encode_www_form(params)}"
  end

  def ons_beta_dimension(source, raw)
    dimension = need_hash(source, raw)
    id = need_string(source, dimension['id'], 'dimension.id')
    label = dimension['label']
    { 'id' => id, 'label' => label.nil? ? id : need_string(source, label, 'dimension.label') }
  end

  def ons_beta_observation(source, raw)
    row = need_hash(source, raw)
    dimensions_value = row['dimensions'].nil? ? {} : need_hash(source, row['dimensions'])
    dimensions = dimensions_value.to_h do |name, raw_dimension|
      [name, ons_beta_dimension(source, raw_dimension)]
    end
    metadata_value = row['metadata'].nil? ? {} : need_hash(source, row['metadata'])
    metadata = metadata_value.each_with_object({}) do |(name, value), result|
      result[name] = need_string(source, value, 'metadata')
    end
    observation = need_string(source, row['observation'], 'observation')
    {
      'dimensions' => dimensions,
      'metadata' => metadata,
      'observation' => observation,
      'numericValue' => ons_beta_numeric_value(observation)
    }
  end

  def parse_ons_beta_observations(payload)
    source = ONS_BETA_OBSERVATIONS_SOURCE_ID
    data = need_hash(source, payload)
    links = need_hash(source, data['links'])
    version_link = need_hash(source, links['version'])
    reference = ons_beta_version_reference(
      need_string(source, version_link['href'], 'version.href')
    )
    total = need_int(source, data['total_observations'], 'total_observations')
    if total.negative?
      raise UkSourceParseError.new(source, 'total_observations must be zero or more')
    end

    unit = if data['unit_of_measure'].nil?
             nil
           else
             need_string(source, data['unit_of_measure'], 'unit_of_measure')
           end
    observations = need_array(source, data['observations'], 'observations').map do |raw|
      ons_beta_observation(source, raw)
    end
    reference.merge(
      'unitOfMeasure' => unit,
      'totalObservations' => total,
      'observations' => observations
    )
  end

  def fetch_ons_beta_version_reference(dataset_id, fetch_impl)
    url = "#{ONS_BETA_API_BASE_URL}/datasets/#{escape_ons_beta_segment(dataset_id)}"
    source = ONS_BETA_OBSERVATIONS_SOURCE_ID
    data = need_hash(source, get_json(source, url, fetch_impl: fetch_impl))
    links = need_hash(source, data['links'])
    latest = need_hash(ONS_BETA_OBSERVATIONS_SOURCE_ID, links['latest_version'])
    ons_beta_version_reference(
      need_string(ONS_BETA_OBSERVATIONS_SOURCE_ID, latest['href'], 'latest_version.href')
    )
  end

  def fetch_ons_beta_observations(dataset_id: DEFAULT_ONS_BETA_DATASET_ID, edition: nil,
                                  version: nil, dimensions: nil, fetch_impl: nil)
    edition_name = edition || DEFAULT_ONS_BETA_EDITION
    version_number = version
    if version_number.nil?
      latest = fetch_ons_beta_version_reference(dataset_id, fetch_impl)
      edition_name = latest['edition']
      version_number = latest['version']
    end
    url = build_ons_beta_observations_url(version: version_number, dataset_id: dataset_id,
                                          edition: edition_name, dimensions: dimensions)
    parse_ons_beta_observations(
      get_json(ONS_BETA_OBSERVATIONS_SOURCE_ID, url, fetch_impl: fetch_impl)
    )
  end
end
