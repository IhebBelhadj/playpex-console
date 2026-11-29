# Playpex.Gamepad: the controller buttons Plasma Bigscreen's input handler
# doesn't send as keys (Y, L3, R3), read with SDL3 for the shell's on-screen
# keyboard (shell/.../ui/keyboard/GamepadExtras.qml). Built by
# tools/build-console.sh, installed by shell/install.sh into
# /usr/lib/qt6/qml/Playpex/Gamepad.
cmake_minimum_required(VERSION 3.22)
project(playpex-gamepad LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

find_package(Qt6 6.6 REQUIRED COMPONENTS Core Qml Test)
find_package(SDL3 REQUIRED CONFIG)
qt_standard_project_setup(REQUIRES 6.6)

# one shared library: the QML plugin itself (the test links it too)
qt_add_library(playpex_gamepad SHARED)
qt_add_qml_module(playpex_gamepad
    URI Playpex.Gamepad
    VERSION 1.0
    PLUGIN_TARGET playpex_gamepad
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/Playpex/Gamepad
    SOURCES src/gamepad.h src/gamepad.cpp
)
target_include_directories(playpex_gamepad PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/src)
target_link_libraries(playpex_gamepad PUBLIC Qt6::Core Qt6::Qml SDL3::SDL3)

enable_testing()
qt_add_executable(tst_gamepad tests/tst_gamepad.cpp)
target_link_libraries(tst_gamepad PRIVATE playpex_gamepad Qt6::Test)
add_test(NAME tst_gamepad COMMAND tst_gamepad)
set_tests_properties(tst_gamepad PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
