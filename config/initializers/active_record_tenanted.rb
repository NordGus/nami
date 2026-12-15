Rails.application.configure do
  config.active_record_tenanted.connection_class = "LedgerRecord"
  config.active_record_tenanted.tenanted_rails_records = false
end
