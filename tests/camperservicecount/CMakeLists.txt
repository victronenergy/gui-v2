#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#

# Tests the standalone RV app's ServiceCount (tools/camperview). The app is built on its own, so
# the component is copied beside the test, where the test finds it without an import.
add_single_file_unit_test(camperservicecount)

set(CAMPER_SERVICE_COUNT_QML "${PROJECT_SOURCE_DIR}/tools/camperview/qml/ServiceCount.qml")
if (VENUS_INSTALL_TESTS)
    install(FILES ${CAMPER_SERVICE_COUNT_QML} DESTINATION ${CMAKE_BINARY_DIR}/install/tests/camperservicecount/)
else()
    configure_file(${CAMPER_SERVICE_COUNT_QML} "${CMAKE_BINARY_DIR}/tests/camperservicecount/ServiceCount.qml" COPYONLY)
endif()
if (WIN32)
    install(FILES ${CAMPER_SERVICE_COUNT_QML}
            CONFIGURATIONS Debug DESTINATION ${CMAKE_INSTALL_BINDIR}/tests/camperservicecount)
endif()
