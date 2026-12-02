TARGET := appletv:clang:12.4:12.0
ARCHS := arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = VideoPaceTV

$(TWEAK_NAME)_FILES = Tweak.x
$(TWEAK_NAME)_CFLAGS = -fobjc-arc
$(TWEAK_NAME)_FRAMEWORKS = UIKit AVFoundation CoreMedia

SUBPROJECTS += VideoPaceTVPrefs

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
