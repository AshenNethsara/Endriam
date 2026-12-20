package com.endriam.app

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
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
                            val pkgInfo = packageManager.getPackageInfo(packageName, 0)
                            val versionName = pkgInfo.versionName ?: "3.2.1"
                            val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                pkgInfo.longVersionCode
                            } else {
                                @Suppress("DEPRECATION")
                                pkgInfo.versionCode.toLong()
                            }
                            val primaryAbi = Build.SUPPORTED_ABIS.firstOrNull() ?: "armeabi-v7a"
                            result.success(
                                mapOf(
                                    "versionName" to versionName,
                                    "versionCode" to versionCode,
                                    "primaryAbi" to primaryAbi,
                                )
                            )
                        } catch (e: Exception) {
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
                            } catch (e: Exception) {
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
                        if (!file.exists()) {
                            result.error("FILE_NOT_FOUND", "APK file not found", null)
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

                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "$packageName.fileprovider",
                                    file
                                )
                                val installIntent = Intent(Intent.ACTION_VIEW).apply {
                                    setDataAndType(uri, "application/vnd.android.package-archive")
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }
                                startActivity(installIntent)
                                result.success("launched")
                            } catch (e: Exception) {
                                result.error("INSTALL_ERR", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
