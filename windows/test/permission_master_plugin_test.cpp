#include <gtest/gtest.h>
#include <windows.h>

#include <memory>
#include <string>
#include <variant>

#include "messages.g.h"
#include "permission_master_plugin.h"

// This demonstrates a simple unit test of the C++ portion of this plugin's
// implementation.
//
// Once you have built the plugin's example app, you can run these tests
// from the command line. For instance, for an x64 debug build, run:
// $ build\windows\x64\plugins\permission_master/Debug\permission_master_test.exe

namespace permission_master {
namespace test {

TEST(PermissionMasterPlugin, GetPlatformVersion) {
  PermissionMasterPlugin plugin;
  ErrorOr<std::string> result = plugin.GetPlatformVersion();

  EXPECT_FALSE(result.has_error());
  // Since the exact string varies by host, just ensure that it's a string
  // with the expected format.
  std::string result_string = result.value();
  EXPECT_TRUE(result_string.rfind("Windows ", 0) == 0);
}

class PermissionMasterStorageTest : public testing::Test {
 protected:
  void SetUp() override {
    registry_path_ = "Software\\permission_master_test_" +
                    std::to_string(GetCurrentProcessId());
    ASSERT_EQ(RegCreateKeyExA(HKEY_CURRENT_USER, registry_path_.c_str(), 0,
                             nullptr, 0, KEY_ALL_ACCESS,
                             nullptr, &test_root_, nullptr), ERROR_SUCCESS);
    ASSERT_EQ(RegOverridePredefKey(HKEY_CURRENT_USER, test_root_), ERROR_SUCCESS);
  }

  void TearDown() override {
    if (!test_root_) return;
    RegOverridePredefKey(HKEY_CURRENT_USER, nullptr);
    RegCloseKey(test_root_);
    RegDeleteTreeA(HKEY_CURRENT_USER, registry_path_.c_str());
  }

 private:
  HKEY test_root_ = nullptr;
  std::string registry_path_;
};

TEST_F(PermissionMasterStorageTest, ClearRemovesOnlyPluginStorage) {
  PermissionMasterPlugin plugin;
  const flutter::EncodableValue value("value");
  ASSERT_TRUE(plugin.StorageWrite("first", &value).value());
  ASSERT_TRUE(plugin.StorageWrite("second", &value).value());
  HKEY sibling = nullptr;
  ASSERT_EQ(RegCreateKeyExA(HKEY_CURRENT_USER, "Software\\unrelated", 0,
                           nullptr, REG_OPTION_VOLATILE, KEY_READ, nullptr,
                           &sibling, nullptr), ERROR_SUCCESS);
  RegCloseKey(sibling);
  ASSERT_TRUE(plugin.StorageClear().value());
  EXPECT_FALSE(plugin.StorageContains("first").value());
  EXPECT_FALSE(plugin.StorageContains("second").value());
  EXPECT_TRUE(plugin.StorageClear().value());
  ASSERT_EQ(RegOpenKeyExA(HKEY_CURRENT_USER, "Software\\unrelated", 0,
                         KEY_READ, &sibling), ERROR_SUCCESS);
  RegCloseKey(sibling);
}

TEST_F(PermissionMasterStorageTest, ReadsLegacyMap) {
  HKEY key = nullptr;
  ASSERT_EQ(RegCreateKeyExA(HKEY_CURRENT_USER,
                           "Software\\permission_master\\PermissionMaster",
                           0, nullptr, 0, KEY_SET_VALUE, nullptr, &key, nullptr), ERROR_SUCCESS);
  const char raw[] = "PM1|theme=dark;line=a\\;b";
  const LONG status = RegSetValueExA(key, "legacy", 0, REG_SZ,
                                    reinterpret_cast<const BYTE*>(raw), sizeof(raw));
  RegCloseKey(key);
  ASSERT_EQ(status, ERROR_SUCCESS);
  PermissionMasterPlugin plugin;
  const auto result = plugin.StorageRead("legacy", nullptr);
  ASSERT_FALSE(result.has_error());
  ASSERT_TRUE(result.value().has_value());
  const auto* map = std::get_if<flutter::EncodableMap>(&result.value().value());
  ASSERT_NE(map, nullptr);
  EXPECT_EQ(map->at(flutter::EncodableValue("theme")), flutter::EncodableValue("dark"));
  EXPECT_EQ(map->at(flutter::EncodableValue("line")), flutter::EncodableValue("a;b"));
}

}  // namespace test
}  // namespace permission_master
