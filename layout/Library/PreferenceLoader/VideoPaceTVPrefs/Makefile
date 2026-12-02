TARGET := appletv:clang:12.4:12.0
ARCHS := arm64

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = VideoPaceTVPrefs
VideoPaceTVPrefs_FILES = XXXRootListController.m
VideoPaceTVPrefs_FRAMEWORKS = UIKit
VideoPaceTVPrefs_PRIVATE_FRAMEWORKS = TVSettingKit
VideoPaceTVPrefs_INSTALL_PATH = /Library/PreferenceBundles
VideoPaceTVPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk

after-install::
	install.exec "killall -9 PineBoard"
