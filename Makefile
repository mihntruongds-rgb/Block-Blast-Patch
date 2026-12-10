ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BlockBlastPatch
BlockBlastPatch_FILES = Tweak.x
BlockBlastPatch_FRAMEWORKS = UIKit Foundation

include $(THEOS)/makefiles/tweak.mk
