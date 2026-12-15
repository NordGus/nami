require "test_helper"

class LedgerRecordTest < ActiveSupport::TestCase
  test "ApplicationRecord is global and LedgerRecord is tenanted" do
    assert_not ApplicationRecord.tenanted?
    assert LedgerRecord.tenanted?
    assert_equal LedgerRecord, ActiveRecord::Tenanted.connection_class
    assert_equal :ledger, LedgerRecord.tenanted_config_name
  end

  test "Rails built-in records stay global" do
    assert_not ActiveStorage::Record.tenanted?
    assert_not ActionText::Record.tenanted?
  end

  test "creates and destroys isolated ledger tenants" do
    tenant = "sample-ledger"

    assert_not LedgerRecord.tenant_exist?(tenant)

    LedgerRecord.create_tenant(tenant) do
      assert_equal tenant, LedgerRecord.current_tenant
      assert LedgerRecord.tenant_exist?(tenant)
    end
  ensure
    LedgerRecord.destroy_tenant(tenant) if LedgerRecord.tenant_exist?(tenant)
  end
end
