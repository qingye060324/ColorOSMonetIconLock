package com.coloros.moneticonlock;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

import java.util.Set;

/**
 * LSPosed hook that blocks ColorOS UXDesign background wallpaper-color sync
 * from overwriting the user's chosen Monet icon palette.
 */
public final class MonetIconLockHook implements IXposedHookLoadPackage {
    private static final String TAG = "[MonetIconLock] ";
    private static final String TARGET_PKG = "com.oplus.uxdesign";
    private static final String ICON_CONFIG_CLASS = "com.oplus.uxicon.helper.IconConfig";
    private static final String PROVIDER_PREFIX = "com.oplus.uxdesign.icon.UxMachineHelperProvider";

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) {
        if (!TARGET_PKG.equals(lpparam.packageName)) {
            return;
        }
        try {
            Class<?> iconConfigClass = XposedHelpers.findClass(ICON_CONFIG_CLASS, lpparam.classLoader);
            Set<XC_MethodHook.Unhook> hooks = XposedBridge.hookAllMethods(
                    iconConfigClass,
                    "isMonoFollowWallpaper",
                    new FollowWallpaperHook()
            );
            XposedBridge.log(TAG + "Hooked IconConfig.isMonoFollowWallpaper in "
                    + lpparam.processName + " (count=" + hooks.size() + ")");
        } catch (Throwable t) {
            XposedBridge.log(TAG + "Failed to hook " + ICON_CONFIG_CLASS + ": " + t);
            XposedBridge.log(t);
        }
    }

    private static final class FollowWallpaperHook extends XC_MethodHook {
        @Override
        protected void beforeHookedMethod(MethodHookParam param) {
            if (isCalledFromHelperProvider()) {
                param.setResult(Boolean.FALSE);
                XposedBridge.log(TAG + "Blocked UxMachineHelperProvider wallpaper color override");
            }
        }
    }

    private static boolean isCalledFromHelperProvider() {
        StackTraceElement[] stack = Thread.currentThread().getStackTrace();
        for (StackTraceElement frame : stack) {
            if (frame.getClassName().startsWith(PROVIDER_PREFIX)) {
                return true;
            }
        }
        return false;
    }
}
