# playpex-keyboard: the console's on-screen keyboard as KWin's Wayland input
# method, so every app's text field gets it (docs/superpowers/specs/
# 2026-11-29-system-keyboard-design.md). GPL-3.0-only (LICENSE): vendor/ is
# Plasma Keyboard's input-method-v1 client, unchanged. Built by
# tools/build-console.sh, installed by shell/install.sh.
cmake_minimum_required(VERSION 3.22)
project(playpex-keyboard LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.6 REQUIRED COMPONENTS Gui Quick Qml WaylandClient Test GuiPrivate WaylandClientPrivate)
find_package(PkgConfig REQUIRED)
pkg_check_modules(XKB REQUIRED IMPORTED_TARGET xkbcommon)
pkg_check_modules(WL REQUIRED IMPORTED_TARGET wayland-client)
find_package(KF6WindowSystem 6.0 REQUIRED)

add_library(ime_core STATIC
    vendor/inputmethod.cpp vendor/inputmethod_p.h
    vendor/inputplugin.cpp vendor/inputplugin.h
    vendor/inputpanelintegration.cpp vendor/inputpanelintegration.h vendor/inputpanelrole.h
    vendor/qwaylandinputpanelshellintegration.cpp vendor/qwaylandinputpanelshellintegration_p.h
    vendor/qwaylandinputpanelsurface.cpp vendor/qwaylandinputpanelsurface_p.h
    vendor/logging.h
    src/imebridge.cpp src/imebridge.h src/logging.cpp src/qwayland-wayland.h
)
qt6_generate_wayland_protocol_client_sources(ime_core PRIVATE_CODE FILES
    /usr/share/wayland-protocols/unstable/input-method/input-method-unstable-v1.xml
)
# Qt's generator includes only wayland-client-core.h; the input-method
# protocol needs wl_keyboard_interface (ECM's, which Plasma Keyboard uses,
# includes wayland-client.h)
target_compile_options(ime_core PUBLIC -include wayland-client.h)
target_include_directories(ime_core PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/vendor ${CMAKE_CURRENT_SOURCE_DIR}/src ${CMAKE_CURRENT_BINARY_DIR})
target_link_libraries(ime_core PUBLIC
    Qt6::Gui Qt6::GuiPrivate Qt6::Quick Qt6::Qml Qt6::WaylandClient Qt6::WaylandClientPrivate
    PkgConfig::XKB PkgConfig::WL KF6::WindowSystem)

qt_add_executable(playpex-keyboard src/main.cpp)
target_link_libraries(playpex-keyboard PRIVATE ime_core)

enable_testing()
qt_add_executable(tst_imebridge tests/tst_imebridge.cpp)
target_link_libraries(tst_imebridge PRIVATE ime_core Qt6::Test)
add_test(NAME tst_imebridge COMMAND tst_imebridge)
set_tests_properties(tst_imebridge PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
