package com.endriam.app

import android.appwidget.AppWidgetManager
import android.content.ClipData
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val PRIVACY_CHANNEL = "com.endriam.app/privacy"
        private const val WIDGET_CHANNEL = "com.endriam.app/widget"
        private const val UPDATER_CHANNEL = "com.endriam.app/updater"
        const val WIDGET_PREFS = "endriam_widget_prefs"
        const val KEY_WIDGET_SUMMARY = "widget_summary"
        const val KEY_WIDGET_STREAK = "widget_streak"
    }

    private fun hasInstallPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PRIVACY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSecureScreen" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        runOnUiThread {
                            if (enabled) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidget" -> {
                        val summary = call.argument<String>("summary") ?: "Ready for today"
                        val streak = call.argument<String>("streak") ?: "0d"
                        val prefs = getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
                        prefs.edit()
                            .putString(KEY_WIDGET_SUMMARY, summary)
                            .putString(KEY_WIDGET_STREAK, streak)
                            .apply()

                        val intent = Intent(this, EndriamWidgetProvider::class.java).apply {
                            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                            val ids = AppWidgetManager.getInstance(applicationContext)
                                .getAppWidgetIds(ComponentName(applicationContext, EndriamWidgetProvider::class.java))
                            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                        }
                        sendBroadcast(intent)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppVersionAndAbi" -> {
                        try {
                            val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                packageManager.getPackageInfo(
                                    packageName,
                                    PackageManager.PackageInfoFlags.of(0)
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getPackageInfo(packageName, 0)
                            }
                            val versionName = pkgInfo.versionName ?: "3.5.0"
                            val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                pkgInfo.longVersionCode
                            } else {
                                @Suppress("DEPRECATION")
                                pkgInfo.versionCode.toLong()
                            }
                            val supportedAbis = Build.SUPPORTED_ABIS?.toList().orEmpty()
                            val supported64 = Build.SUPPORTED_64_BIT_ABIS?.toList().orEmpty()
                            val primaryAbi = supported64.firstOrNull()
                                ?: supportedAbis.firstOrNull()
                                ?: "armeabi-v7a"
                            result.success(
                                mapOf(
                                    "versionName" to versionName,
                                    "versionCode" to versionCode,
                                    "primaryAbi" to primaryAbi,
                                    "supportedAbis" to supportedAbis,
                                    "supported64BitAbis" to supported64,
                                )
                            )
                        } catch (e: Throwable) {
                            result.error("VERSION_ERR", e.message, null)
                        }
                    }
                    "canInstallPackages" -> {
                        result.success(hasInstallPermission())
                    }
                    "openInstallPermissionSettings" -> {
                        runOnUiThread {
                            try {
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                    val permIntent = Intent(
                                        Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                        Uri.parse("package:$packageName")
                                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                    startActivity(permIntent)
                                }
                                result.success(true)
                            } catch (e: Throwable) {
                                result.error("PERM_ERR", e.message, null)
                            }
                        }
                    }
                    "installApk" -> {
                        val path = call.argument<String>("filePath")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_PATH", "APK path is empty", null)
                            return@setMethodCallHandler
                        }
                        val file = File(path)
                        if (!file.exists() || file.length() < 1024L) {
                            result.error("FILE_NOT_FOUND", "APK file not found or empty", null)
                            return@setMethodCallHandler
                        }
                        runOnUiThread {
                            try {
                                if (!hasInstallPermission()) {
                                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                        val permIntent = Intent(
                                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                            Uri.parse("package:$packageName")
                                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                        startActivity(permIntent)
                                    }
                                    result.success("needs_permission")
                                    return@runOnUiThread
                                }

                                // Pre-validate APK archive readability to prevent Package Installer crash
                                val archiveInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                    packageManager.getPackageArchiveInfo(
                                        file.absolutePath,
                                        PackageManager.PackageInfoFlags.of(0)
                                    )
                                } else {
                                    @Suppress("DEPRECATION")
                                    packageManager.getPackageArchiveInfo(file.absolutePath, 0)
                                }
                                if (archiveInfo == null) {
                                    result.error(
                                        "INVALID_APK",
                                        "Downloaded APK archive is corrupted or unreadable.",
                                        null
                                    )
                                    return@runOnUiThread
                                }

                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "$packageName.fileprovider",
                                    file
                                )
                                val installIntent = Intent(Intent.ACTION_VIEW).apply {
                                    setDataAndType(uri, "application/vnd.android.package-archive")
                                    clipData = ClipData.newRawUri("Endriam Update APK", uri)
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }

                                val resolved = packageManager.queryIntentActivities(
                                    installIntent,
                                    PackageManager.MATCH_DEFAULT_ONLY
                                )
                                if (resolved.isEmpty()) {
                                    result.error(
                                        "NO_INSTALLER",
                                        "No Android package installer available to handle APK.",
                                        null
                                    )
                                    return@runOnUiThread
                                }
                                for (info in resolved) {
                                    grantUriPermission(
                                        info.activityInfo.packageName,
                                        uri,
                                        Intent.FLAG_GRANT_READ_URI_PERMISSION
                                    )
                                }

                                startActivity(installIntent)
                                result.success("launched")
                            } catch (e: Throwable) {
                                result.error("INSTALL_ERR", e.message ?: e.toString(), null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
