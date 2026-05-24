require "simplecov"

SimpleCov.start "rails" do
  enable_coverage :branch
  add_group "Services", "app/services"
  minimum_coverage_by_file line: 0
  minimum_coverage line: 0, branch: 0
end

SimpleCov.minimum_coverage_by_file line: 0
SimpleCov.minimum_coverage line: 0

# Enforce a 90% line coverage minimum on app/services only.
SimpleCov.at_exit do
  SimpleCov.result.format!
  services_files = SimpleCov.result.files.select { |f| f.filename.include?("/app/services/") }
  if services_files.any?
    total_lines = services_files.sum { |f| f.covered_lines.count + f.missed_lines.count }
    covered_lines = services_files.sum { |f| f.covered_lines.count }
    pct = total_lines.zero? ? 100.0 : (covered_lines.to_f / total_lines * 100)
    if pct < 90.0
      warn "SimpleCov: app/services coverage #{pct.round(2)}% is below the 90% minimum"
      exit 1 if ENV["CI"]
    end
  end
end

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
    expectations.syntax = :expect
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.example_status_persistence_file_path = "spec/examples.txt"
  config.disable_monkey_patching!
  config.warnings = false

  config.default_formatter = "doc" if config.files_to_run.one?

  config.profile_examples = 10
  config.order = :random
  Kernel.srand config.seed
end
