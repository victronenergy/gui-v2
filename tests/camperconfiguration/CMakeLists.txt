#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#

# Tests the standalone RV app's connection options (tools/camperview). The app is built on its
# own, so this compiles just the parser and its address helper.
find_package(Qt6 ${REQUIRED_QT_VERSION} COMPONENTS Core Test REQUIRED)

qt_add_executable(tst_camperconfiguration
    tst_camperconfiguration.cpp
    ${PROJECT_SOURCE_DIR}/tools/camperview/camperconfiguration.cpp
    ${PROJECT_SOURCE_DIR}/src/mqttaddress.cpp
)
target_include_directories(tst_camperconfiguration PRIVATE
    ${PROJECT_SOURCE_DIR}/tools/camperview
    ${PROJECT_SOURCE_DIR}/src
)
target_link_libraries(tst_camperconfiguration PRIVATE Qt6::Core Qt6::Test)

# Installed like the other unit tests (cmake/UnitTests.cmake), so it runs beside the deployed Qt.
if (VENUS_INSTALL_TESTS)
    install(TARGETS tst_camperconfiguration DESTINATION ${CMAKE_BINARY_DIR}/install/tests/)
endif()
if (WIN32)
    install(TARGETS tst_camperconfiguration CONFIGURATIONS Debug DESTINATION ${CMAKE_INSTALL_BINDIR})
endif()

add_test(NAME tst_camperconfiguration COMMAND tst_camperconfiguration)
