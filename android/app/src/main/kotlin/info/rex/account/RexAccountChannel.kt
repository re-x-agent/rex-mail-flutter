package info.rex.account

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Flutter bridge: info.rex.libre/account (addAccount / updateTokens / removeAccount / accountExists). */
class RexAccountChannel(private val ctx: Context) {
    fun register(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "info.rex.libre/account")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "addAccount" -> {
                            RexAccount.put(
                                ctx, call.argument<String>("email")!!, call.argument<String>("refreshToken") ?: "",
                                call.argument<String>("accessToken")!!, (call.argument<Number>("expiresAt") ?: 0).toLong(),
                                call.argument<String>("issuer")!!, call.argument<String>("clientId")!!,
                                call.argument<String>("services"),
                            )
                            result.success(true)
                        }
                        "updateTokens" -> {
                            RexAccount.update(
                                ctx, call.argument<String>("accessToken")!!, call.argument<String>("refreshToken"),
                                (call.argument<Number>("expiresAt") ?: 0).toLong(),
                            )
                            result.success(true)
                        }
                        "removeAccount" -> { RexAccount.removeAll(ctx); result.success(true) }
                        "accountExists" -> result.success(RexAccount.accounts(ctx).isNotEmpty())
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("account_error", e.message, null)
                }
            }
    }
}
