require "test_helper"

class SeedsTest < ActiveSupport::TestCase
  OWNER_ENV = {
    "OWNER_EMAIL" => "seed.owner@example.test",
    "OWNER_NAME" => "SAMPLE Seed Owner",
    "OWNER_PHONE" => "0700000099",
    "OWNER_PASSWORD" => "a-long-test-password"
  }.freeze

  test "seeding creates the owner once and never overwrites it" do
    with_env(OWNER_ENV) do
      assert_difference "User.count", 1 do
        run_seeds
      end

      owner = User.find_by!(email_address: "seed.owner@example.test")
      assert owner.owner?
      assert owner.authenticate("a-long-test-password")

      with_env("OWNER_PASSWORD" => "a-different-password-123") do
        assert_no_difference "User.count" do
          run_seeds
        end
      end

      assert owner.reload.authenticate("a-long-test-password")
    end
  end

  test "seeding without OWNER_EMAIL creates nobody and says so" do
    with_env("OWNER_EMAIL" => nil) do
      assert_no_difference "User.count" do
        _out, err = capture_io { run_seeds }

        assert_match "OWNER_EMAIL", err
      end
    end
  end

  private

  def run_seeds
    load Rails.root.join("db/seeds.rb")
  end

  def with_env(vars)
    before = vars.keys.index_with { |key| ENV[key] }
    vars.each { |key, value| ENV[key] = value }
    yield
  ensure
    before.each { |key, value| ENV[key] = value }
  end
end
