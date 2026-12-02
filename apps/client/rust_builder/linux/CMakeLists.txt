# Cargokit integration for the Droply Rust FFI bridge.
cmake_minimum_required(VERSION 3.10)
cmake_policy(SET CMP0079 NEW)

set(PROJECT_NAME "droply_bridge")
project(${PROJECT_NAME} LANGUAGES CXX)

include("../cargokit/cmake/cargokit.cmake")

# This CMakeLists.txt lives in apps/client/rust_builder/linux.
# Four parent directories lead back to the repository root.
set(DROPLY_RUST_MANIFEST_DIR "../../../../crates/droply-bridge")

apply_cargokit(${PROJECT_NAME} "${DROPLY_RUST_MANIFEST_DIR}" droply_bridge "")

target_link_libraries(${BINARY_NAME} PRIVATE "${${PROJECT_NAME}_cargokit_lib}")

set(droply_bridge_bundled_libraries
  "${${PROJECT_NAME}_cargokit_lib}"
  PARENT_SCOPE
)
