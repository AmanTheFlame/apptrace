package com.apptrace.flutter

import android.content.Context
import com.apptrace.AppTrace
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

class AppTraceFlutterPlugin : FlutterPlugin, MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.apptrace/flutter")
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "start" -> {
                AppTrace.init(context)
                result.success(null)
            }
            "logEvent" -> {
                val title = call.argument<String>("title") ?: ""
                val subtitle = call.argument<String>("subtitle") ?: ""
                val meta = call.argument<String>("meta") ?: "Analytics"
                AppTrace.logEvent(title = title, subtitle = subtitle, meta = meta)
                result.success(null)
            }
            "logCrash" -> {
                val message = call.argument<String>("message") ?: "Unknown error"
                val subtitle = call.argument<String>("subtitle") ?: ""
                AppTrace.logCrash(throwable = RuntimeException(message), subtitle = subtitle)
                result.success(null)
            }
            "openInspector" -> {
                AppTrace.openInspector(context)
                result.success(null)
            }
            "showFloatingBubble" -> {
                AppTrace.openAsBubble(context)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
