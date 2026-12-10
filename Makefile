ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BlockBlastGlass
BlockBlastGlass_FILES = MenuTweak.x
BlockBlastGlass_CFLAGS = -fobjc-arc
BlockBlastGlass_FRAMEWORKS = UIKit Foundation QuartzCore
BlockBlastGlass_LIBRARIES = substrate

include $(THEOS)/makefiles/tweak.mk
