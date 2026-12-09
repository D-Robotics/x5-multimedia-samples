
GLOBAL_INSTALL_DIR := $(PRO_ROOT)sunrise_camera
CROSS_COMPILE ?= /opt/arm-gnu-toolchain-11.3.rel1-x86_64-aarch64-none-linux-gnu/bin/aarch64-none-linux-gnu-
BOARD_BUILD := 0
ifeq ($(wildcard $(CROSS_COMPILE)gcc),)
CROSS_COMPILE := aarch64-linux-gnu-
BOARD_BUILD := 1
endif

COMPILE_PREFIX := $(CROSS_COMPILE)
CFLAGS_EX  := -Wall -g -O2 -fstack-protector

ifeq ($(BOARD_BUILD),0)
HR_TOP_DIR = $(shell realpath ${PRO_ROOT}/../../../../)
ifeq ($(HR_BUILD_OUTPUT_DIR),)
HR_BUILD_OUTPUT_DIR = ${HR_TOP_DIR}/out
$(info HR_BUILD_OUTPUT_DIR not set so use default path: [$(HR_BUILD_OUTPUT_DIR)])
endif
else
HR_TOP_DIR = /usr/hobot
ifeq ($(HR_BUILD_OUTPUT_DIR),)
HR_BUILD_OUTPUT_DIR = ${HR_TOP_DIR}
endif
endif

ifneq ($(MAKECMDGOALS), clean)
ifeq ($(wildcard $(HR_BUILD_OUTPUT_DIR)),)
    $(info HR_BUILD_OUTPUT_DIR [$(HR_BUILD_OUTPUT_DIR)], is not exit. )
    $(info -  The meaning of HR_BUILD_OUTPUT_DIR is the directory where the SDK compiles the output results)
    $(info -  Two methods to solve it:)
    $(info -    1. export HR_BUILD_OUTPUT_DIR=...)
    $(info -    2. Directly modify the default value of HR_BUILD_OUTPUT_DIR in line 33 of this document.)
    $(error exit)
else
    $(info HR_BUILD_OUTPUT_DIR directory is exit: [$(HR_BUILD_OUTPUT_DIR)])
endif
endif

ifeq ($(BOARD_BUILD),0)
BUILD_OUT_DIR ?= $(HR_BUILD_OUTPUT_DIR)/build

HBRE_LIB ?= $(BUILD_OUT_DIR)/hbre_deps/usr/lib
HBRE_INC ?= $(BUILD_OUT_DIR)/hbre_deps
endif

CHIP_ID ?= CHIP_X5_SOM
############################################################
# MODULE_SYSTEM := y
MODULE_VPP := y
# MODULE_NETWORK := y
# MODULE_RECORD := y
# MODULE_ALARM := y
# MODULE_RTSP := y
MODULE_WEBSOCKET := y
MODULE_MEDIA_SERVER := y
# MODULE_ENABLE_ASAN := y

subdir :=
subdir += common
subdir += communicate
# subdir += Transport
# subdir += Record

ifeq ($(MODULE_SYSTEM), y)
	CFLAGS_EX += -DMODULE_SYSTEM
	subdir += System
endif
ifeq ($(MODULE_VPP), y)
	CFLAGS_EX += -DMODULE_VPP
	subdir += Platform/$(PLATFORM)
endif
ifeq ($(MODULE_NETWORK), y)
	CFLAGS_EX += -DMODULE_NETWORK
	subdir += Network
endif
ifeq ($(MODULE_RECORD), y)
	CFLAGS_EX += -DMODULE_RECORD
endif
ifeq ($(MODULE_ALARM), y)
	CFLAGS_EX += -DMODULE_ALARM
	subdir += Alarm
endif
ifeq ($(MODULE_RTSP), y)
	CFLAGS_EX += -DMODULE_RTSP
	subdir += Transport/rtspserver/live555
	subdir += Transport/rtspserver
endif
ifeq ($(MODULE_WEBSOCKET), y)
	CFLAGS_EX += -DMODULE_WEBSOCKET
	subdir += Transport/websocket
endif
ifeq ($(MODULE_MEDIA_SERVER), y)
	CFLAGS_EX += -DMODULE_MEDIA_SERVER
	subdir += WebServer/
	subdir += Transport/media_server/mk_api
	subdir += Transport/media_server
endif
subdir += main

############################################################
ifeq ($(MODULE_VPP), y)
	PLATFORM_LIBS_NAME := cam vpf hbmem multimedia avformat avcodec avutil swresample ffmedia gdcbin cjson alog dnn cnn_intf hbrt_bayes_aarch64 drm z dl rt pthread mk_api jsoncpp zlmediakit zltoolkit mov ext-codec mpeg flv ssl crypto
	# libudev is optional (HDMI hotplug via udev events). Enable it only when
	# libudev.h exists; otherwise vp_display falls back to timerfd polling, so
	# on-board builds do not fail when libudev-dev is missing (RDK-1663).
	# BOARD_BUILD=1: check the board rootfs; otherwise check the SDK sysroot.
ifeq ($(BOARD_BUILD),1)
UDEV_HEADER := $(wildcard /usr/include/libudev.h)
else
UDEV_HEADER := $(wildcard $(HR_BUILD_OUTPUT_DIR)/deploy/system/usr/include/libudev.h)
endif
ifneq ($(UDEV_HEADER),)
PLATFORM_LIBS_NAME += udev
CFLAGS_EX += -DVP_DISPLAY_HAVE_UDEV
endif
	PLATFORM_LIBS += $(patsubst %,-l%,$(PLATFORM_LIBS_NAME))
	LDFLAGS_EX += -L$(HBRE_LIB) -L$(HR_BUILD_OUTPUT_DIR)/deploy/system/usr/lib
endif

ifeq ($(MODULE_ENABLE_ASAN), y)
	PLATFORM_LIBS += -lasan
	CFLAGS_EX += -fsanitize=address -static-libasan -lasan
endif

GLOBAL_EXTERN_INC_DIR += $(HBRE_INC) $(HR_BUILD_OUTPUT_DIR)/deploy/system/usr
