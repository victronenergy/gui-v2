#
# Copyright (C) 2024 Victron Energy B.V.
# See LICENSE.txt for license information.
#

if (NOT CMAKE_CROSSCOMPILING)
    set(VENUS_DESKTOP_BUILD ON)
endif()
if (${VENUS_DESKTOP_BUILD})
    add_compile_definitions(VENUS_DESKTOP_BUILD)
    enable_testing()
endif()

include(../cmake/UnitTests.cmake)

add_subdirectory(aggregatedevicemodel)
add_subdirectory(aggregatetankmodel)
add_subdirectory(alldevicesmodel)
add_subdirectory(allservicesmodel)
add_subdirectory(backendconnection)
add_subdirectory(basetankdevice)
add_subdirectory(basetankdevicemodel)
add_subdirectory(branding)
add_subdirectory(camperconfiguration)
add_subdirectory(camperservicecount)
add_subdirectory(camperstate)
add_subdirectory(classandvrminstancemodel)
add_subdirectory(combinedlistmodel)
add_subdirectory(device)
add_subdirectory(emergencychargecard)
add_subdirectory(filtereddevicemodel)
add_subdirectory(filteredservicemodel)
add_subdirectory(firmwareversion)
add_subdirectory(frameratemodel)
add_subdirectory(genericinput)
add_subdirectory(installerinformation)
add_subdirectory(iochannelgroupmodel)
add_subdirectory(iochannelproxymodel)
add_subdirectory(iochannelshowdetails)
add_subdirectory(listitemcomponentmodel)
add_subdirectory(mockcoverage)
add_subdirectory(networkservices)
add_subdirectory(notificationtoast)
add_subdirectory(pagepreloader)
add_subdirectory(pagestack)
add_subdirectory(quantityobjectmodel)
add_subdirectory(runtimedevicemodel)
add_subdirectory(screenblanker)
add_subdirectory(shellydevicemodel)
add_subdirectory(solarinputmodel)
add_subdirectory(solaryieldmodel)
add_subdirectory(sortedruntimedevicemodel)
add_subdirectory(splashsequence)
add_subdirectory(switchableoutput)
add_subdirectory(listswitch)
add_subdirectory(plugindataitem)
add_subdirectory(plugindevicemodel)
add_subdirectory(plugindatapathmodel)
add_subdirectory(pluginmodellistview)
add_subdirectory(pluginwordsandicons)
add_subdirectory(pluginpalette)
add_subdirectory(plugincard)
add_subdirectory(plugincardlistview)
add_subdirectory(pluginbutton)
add_subdirectory(pluginconfirmationdialog)
add_subdirectory(pluginlabel)
add_subdirectory(guipluginloader)
add_subdirectory(pluginpagestack)
add_subdirectory(uitestutils)
add_subdirectory(units)
add_subdirectory(visibleitemmodel)
add_subdirectory(wifimodel)

find_package(Python3 COMPONENTS Interpreter)

# Tests that load plugins, compiled at build time with tools/gui-v2-plugin-compiler.py.
if (Python3_Interpreter_FOUND)
    set(TEST_PLUGINS_DIR "${CMAKE_BINARY_DIR}/test-plugins")
    add_subdirectory(plugins)
    add_subdirectory(quickaccesspanecards)
endif()

# Tests for the Python tools: the Victron.GuiPlugins API record, the plugin
# compiler, the .gxa and .gxb builders, the Branding property list, the module dependency rules,
# and the theme pruner.
if (Python3_Interpreter_FOUND)
    # -B: do not write __pycache__ directories into the source tree.
    add_test(NAME tst_guipluginsapi
        COMMAND ${Python3_EXECUTABLE} -B -m unittest discover -s ${CMAKE_CURRENT_SOURCE_DIR}/guipluginsapi -p "test_*.py")
    add_test(NAME tst_plugincompiler
        COMMAND ${Python3_EXECUTABLE} -B -m unittest discover -s ${CMAKE_CURRENT_SOURCE_DIR}/plugincompiler -p "test_*.py")
    add_test(NAME tst_gxabuilder
        COMMAND ${Python3_EXECUTABLE} -B -m unittest discover -s ${CMAKE_CURRENT_SOURCE_DIR}/gxabuilder -p "test_*.py")
    add_test(NAME tst_gxbbuilder
        COMMAND ${Python3_EXECUTABLE} -B -m unittest discover -s ${CMAKE_CURRENT_SOURCE_DIR}/gxbbuilder -p "test_*.py")
    add_test(NAME tst_brandingproperties
        COMMAND ${Python3_EXECUTABLE} -B -m unittest discover -s ${CMAKE_CURRENT_SOURCE_DIR}/brandingproperties -p "test_*.py")
    add_test(NAME tst_moduledependencies
        COMMAND ${Python3_EXECUTABLE} -B -m unittest discover -s ${CMAKE_CURRENT_SOURCE_DIR}/moduledependencies -p "test_*.py")
    add_test(NAME tst_themepruner
        COMMAND ${Python3_EXECUTABLE} -B -m unittest discover -s ${CMAKE_CURRENT_SOURCE_DIR}/themepruner -p "test_*.py")
    add_test(NAME tst_uicomparisonsummary
        COMMAND ${Python3_EXECUTABLE} -B -m unittest discover -s ${CMAKE_CURRENT_SOURCE_DIR}/uicomparisonsummary -p "test_*.py")
    add_test(NAME tst_uicaptureandcompare
        COMMAND ${Python3_EXECUTABLE} -B -m unittest discover -s ${CMAKE_CURRENT_SOURCE_DIR}/uicaptureandcompare -p "test_*.py")
    # Lets tst_plugincompiler run qmllint on the example custom branding plugins, against the
    # Victron.Branding module in the build directory.
    if (TARGET Qt6::qmllint)
        set_property(TEST tst_plugincompiler APPEND PROPERTY ENVIRONMENT
            "GUI_V2_QMLLINT=$<TARGET_FILE:Qt6::qmllint>" "GUI_V2_QML_IMPORT_PATH=${CMAKE_BINARY_DIR}")
    endif()
    # Lets tst_plugincompiler check that the branding plugin compiler writes the same resource
    # data as rcc.
    if (TARGET Qt6::rcc)
        set_property(TEST tst_plugincompiler APPEND PROPERTY ENVIRONMENT "GUI_V2_RCC=$<TARGET_FILE:Qt6::rcc>")
    endif()
endif()
