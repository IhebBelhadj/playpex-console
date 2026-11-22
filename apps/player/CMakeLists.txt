# playpex-player: Playpex's player for the console and Playpex TV (console
# plan D6): libmpv draws the video (mpvqt), Playpex's player UI sits on top
# in the same window (a transparent Qt WebEngine view, QWebChannel to mpv).
cmake_minimum_required(VERSION 3.22)
project(playpex-player LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

find_package(Qt6 6.6 REQUIRED COMPONENTS Core Gui Quick Qml WebEngineQuick WebChannel)
find_package(MpvQt REQUIRED)

qt_add_executable(playpex-player src/main.cpp src/mpvitem.cpp src/mpvitem.h)
# the module inside the binary, where the engine looks (qrc:/qt/qml/Playpex/
# Player): the installed copy has no Playpex/ folder beside it to fall back on
qt_add_qml_module(playpex-player
    URI Playpex.Player
    VERSION 1.0
    RESOURCE_PREFIX /qt/qml
    QML_FILES qml/Main.qml
)
target_link_libraries(playpex-player PRIVATE
    Qt6::Core Qt6::Gui Qt6::Quick Qt6::Qml Qt6::WebEngineQuick Qt6::WebChannel MpvQt::MpvQt)
install(TARGETS playpex-player RUNTIME DESTINATION bin)
