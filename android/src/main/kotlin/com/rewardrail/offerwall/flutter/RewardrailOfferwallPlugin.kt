package com.rewardrail.offerwall.flutter

import android.app.Activity
import android.content.Context
import com.rewardrail.offerwall.OfferwallConfig
import com.rewardrail.offerwall.OfferwallListener
import com.rewardrail.offerwall.OfferwallOptions
import com.rewardrail.offerwall.Rewardrail
import com.rewardrail.offerwall.RewardrailError
import com.rewardrail.offerwall.UserLink
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/**
 * Bridges the Dart API (package:rewardrail_offerwall) to the Rewardrail Android SDK.
 * Errors use the SDK's RewardrailError.Code names (e.g. BAD_SIGNATURE); the Dart side maps them.
 */
class RewardrailOfferwallPlugin : FlutterPlugin, MethodCallHandler, ActivityAware {
    private var channel: MethodChannel? = null
    private lateinit var context: Context
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) { activity = binding.activity }
    override fun onDetachedFromActivityForConfigChanges() { activity = null }
    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) { activity = binding.activity }
    override fun onDetachedFromActivity() { activity = null }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "init" -> init(call, result)
            "isInitialized" -> result.success(Rewardrail.isInitialized())
            "setUser" -> setUser(call, result)
            "setAdvertisingIdConsent" -> {
                Rewardrail.setAdvertisingIdConsent(call.argument<Boolean>("granted") == true)
                result.success(null)
            }
            "setAdvertisingId" -> result.success(null)   // iOS only (IDFA)
            "showOfferwall" -> showOfferwall(call, result)
            else -> result.notImplemented()
        }
    }

    private fun init(call: MethodCall, result: Result) {
        try {
            val builder = OfferwallConfig.Builder(context, call.argument<String>("placementKey").orEmpty())
            call.argument<String>("endpoint")?.takeIf { it.isNotBlank() }?.let { builder.endpoint(it.trim()) }
            builder.fullscreen(call.argument<Boolean>("fullscreen") == true)
            call.argument<Number>("loaderBackgroundColor")?.let { builder.loaderBackgroundColor(it.toLong().toInt()) }
            call.argument<String>("loaderLogo")?.takeIf { it.isNotBlank() }?.let { name ->
                val id = drawableId(name)
                if (id == 0) {
                    result.error(INVALID_CONFIG, "No drawable or mipmap named \"$name\" in the app (loaderLogo).", null)
                    return
                }
                builder.loaderLogo(id)
            }
            builder.advertisingIdConsent(call.argument<Boolean>("advertisingIdConsent") == true)
            Rewardrail.init(builder.build())
            result.success(null)
        } catch (e: IllegalArgumentException) {
            result.error(INVALID_CONFIG, e.message.orEmpty().removePrefix("Rewardrail: "), null)
        }
    }

    private fun setUser(call: MethodCall, result: Result) {
        val timestamp = call.argument<Number>("timestamp")?.toLong()
        if (timestamp == null) {
            result.error(INVALID_USER_LINK, "timestamp is missing.", null)
            return
        }
        try {
            Rewardrail.setUser(UserLink(call.argument<String>("userId").orEmpty().trim(), timestamp, call.argument<String>("signature").orEmpty()))
            result.success(null)
        } catch (e: IllegalArgumentException) {
            result.error(INVALID_USER_LINK, e.message.orEmpty().removePrefix("Rewardrail: "), null)
        }
    }

    private fun showOfferwall(call: MethodCall, result: Result) {
        val id = call.argument<Number>("id")?.toInt() ?: 0
        val host = activity
        result.success(null)
        if (host == null) {
            send(id, "failed", "code" to "NO_PRESENTER", "message" to "There is no Flutter activity to open the offerwall from.")
            return
        }
        val options = try {
            OfferwallOptions.Builder().placement(call.argument<String>("placement")).language(call.argument<String>("language")).apply {
                call.argument<Map<String, String>>("subs")?.forEach { (k, v) -> sub(k.removePrefix("sub").toIntOrNull() ?: 0, v) }
            }.build()
        } catch (e: IllegalArgumentException) {
            send(id, "failed", "code" to INVALID_CONFIG, "message" to e.message.orEmpty().removePrefix("Rewardrail: "))
            return
        }
        Rewardrail.showOfferwall(host, options, object : OfferwallListener {
            override fun onOfferwallShowed() = send(id, "showed")
            override fun onOfferStarted(offerId: String) = send(id, "offerStarted", "offerId" to offerId)
            override fun onOfferwallClosed() = send(id, "closed")
            override fun onFailed(error: RewardrailError) = send(id, "failed", "code" to error.code.name, "message" to error.message)
        })
    }

    /** The SDK calls its listener on the main thread, which is where the channel must be used. */
    private fun send(id: Int, event: String, vararg extra: Pair<String, Any?>) {
        channel?.invokeMethod("onEvent", mapOf("id" to id, "event" to event, *extra))
    }

    private fun drawableId(name: String): Int {
        val res = context.resources
        return res.getIdentifier(name, "drawable", context.packageName).takeIf { it != 0 }
            ?: res.getIdentifier(name, "mipmap", context.packageName)
    }

    private companion object {
        const val CHANNEL = "com.rewardrail/offerwall"
        const val INVALID_CONFIG = "INVALID_CONFIG"
        const val INVALID_USER_LINK = "INVALID_USER_LINK"
    }
}
