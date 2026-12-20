package io.github.ismaher.mouid

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Reads the battery-optimisation state and opens the system screens the
 * reminder check links to. Channel: muied/system_settings.
 */
class SystemSettingsPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "muied/system_settings").also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val ctx = context ?: return result.error("no_context", null, null)
        when (call.method) {
            "sdkInt" -> result.success(Build.VERSION.SDK_INT)
            "isIgnoringBatteryOptimizations" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                    result.success(true)
                } else {
                    val pm = ctx.getSystemService(Context.POWER_SERVICE) as PowerManager
                    result.success(pm.isIgnoringBatteryOptimizations(ctx.packageName))
                }
            }
            "open" -> result.success(open(ctx, call.argument<String>("target") ?: "app"))
            else -> result.notImplemented()
        }
    }

    private fun open(ctx: Context, target: String): Boolean {
        val pkg = ctx.packageName
        val appDetails = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.parse("package:$pkg"),
        )
        val sdk = Build.VERSION.SDK_INT
        val first: Intent? = when (target) {
            "notifications" -> if (sdk >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, pkg)
            } else null
            "exactAlarms" -> if (sdk >= Build.VERSION_CODES.S) {
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$pkg"))
            } else null
            // From Android 12 the "Unrestricted" choice sits in App info >
            // Battery, so app details is the closer screen there.
            "battery" -> if (sdk in Build.VERSION_CODES.M until Build.VERSION_CODES.S) {
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            } else null
            else -> null
        }
        for (intent in listOfNotNull(first, appDetails)) {
            try {
                ctx.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (_: ActivityNotFoundException) {
            } catch (_: SecurityException) {
            }
        }
        return false
    }
}
