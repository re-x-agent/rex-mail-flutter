package info.rex.account

import android.accounts.AbstractAccountAuthenticator
import android.accounts.Account
import android.accounts.AccountAuthenticatorResponse
import android.accounts.AccountManager
import android.content.Context
import android.os.Bundle
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

class RexAuthenticator(private val ctx: Context) : AbstractAccountAuthenticator(ctx) {

    override fun addAccount(
        response: AccountAuthenticatorResponse?, accountType: String?, authTokenType: String?,
        requiredFeatures: Array<out String>?, options: Bundle?,
    ): Bundle = Bundle().apply {
        // Sign-in happens in the app (OIDC); a settings-side "add" opens the app instead.
        val intent = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)
        if (intent != null) putParcelable(AccountManager.KEY_INTENT, intent)
        else {
            putInt(AccountManager.KEY_ERROR_CODE, AccountManager.ERROR_CODE_UNSUPPORTED_OPERATION)
            putString(AccountManager.KEY_ERROR_MESSAGE, "Sign in from the app")
        }
    }

    override fun getAuthToken(
        response: AccountAuthenticatorResponse?, account: Account, authTokenType: String?, options: Bundle?,
    ): Bundle {
        val am = AccountManager.get(ctx)
        val type = authTokenType ?: RexAccount.TOKEN_TYPE_DEFAULT
        val expiresAt = am.getUserData(account, RexAccount.KEY_EXPIRES_AT)?.toLongOrNull() ?: 0L
        val cached = am.peekAuthToken(account, type)
        if (!cached.isNullOrEmpty() && expiresAt - System.currentTimeMillis() > 60_000) {
            return result(account, cached, expiresAt, type)
        }
        return try {
            refresh(am, account, type)
        } catch (e: Exception) {
            Bundle().apply {
                putInt(AccountManager.KEY_ERROR_CODE, AccountManager.ERROR_CODE_NETWORK_ERROR)
                putString(AccountManager.KEY_ERROR_MESSAGE, e.message ?: "refresh failed")
            }
        }
    }

    private fun refresh(am: AccountManager, account: Account, type: String): Bundle {
        val issuer = am.getUserData(account, RexAccount.KEY_ISSUER) ?: error("no issuer")
        val clientId = am.getUserData(account, RexAccount.KEY_CLIENT_ID) ?: error("no client_id")
        val refreshToken = am.getPassword(account)
        if (refreshToken.isNullOrEmpty()) error("no refresh token")
        val tokenEndpoint = JSONObject(httpGet("${issuer.trimEnd('/')}/.well-known/openid-configuration"))
            .getString("token_endpoint")
        val body = "grant_type=refresh_token&client_id=${enc(clientId)}&refresh_token=${enc(refreshToken)}"
        val json = JSONObject(httpPost(tokenEndpoint, body))
        val access = json.getString("access_token")
        val expiresAt = System.currentTimeMillis() + json.optLong("expires_in", 3600) * 1000
        json.optString("refresh_token").takeIf { it.isNotEmpty() }?.let { am.setPassword(account, it) }
        am.setAuthToken(account, type, access)
        am.setUserData(account, RexAccount.KEY_EXPIRES_AT, expiresAt.toString())
        return result(account, access, expiresAt, type)
    }

    private fun result(account: Account, token: String, expiresAt: Long, type: String) = Bundle().apply {
        putString(AccountManager.KEY_ACCOUNT_NAME, account.name)
        putString(AccountManager.KEY_ACCOUNT_TYPE, account.type)
        putString(AccountManager.KEY_AUTHTOKEN, token)
        putLong("android.accounts.expiry", expiresAt)
    }

    private fun enc(s: String) = URLEncoder.encode(s, "UTF-8")

    private fun httpGet(url: String): String {
        val c = URL(url).openConnection() as HttpURLConnection
        c.connectTimeout = 10_000; c.readTimeout = 10_000
        return c.inputStream.bufferedReader().use { it.readText() }
    }

    private fun httpPost(url: String, body: String): String {
        val c = URL(url).openConnection() as HttpURLConnection
        c.requestMethod = "POST"; c.doOutput = true
        c.connectTimeout = 10_000; c.readTimeout = 10_000
        c.setRequestProperty("Content-Type", "application/x-www-form-urlencoded")
        c.outputStream.use { it.write(body.toByteArray()) }
        val stream = if (c.responseCode in 200..299) c.inputStream else c.errorStream
        val text = stream.bufferedReader().use { it.readText() }
        if (c.responseCode !in 200..299) error("token endpoint ${c.responseCode}")
        return text
    }

    override fun editProperties(r: AccountAuthenticatorResponse?, accountType: String?): Bundle = Bundle()
    override fun confirmCredentials(r: AccountAuthenticatorResponse?, a: Account?, o: Bundle?): Bundle? = null
    override fun getAuthTokenLabel(authTokenType: String?): String = "Libre Corp ($authTokenType)"
    override fun updateCredentials(r: AccountAuthenticatorResponse?, a: Account?, t: String?, o: Bundle?): Bundle? = null
    override fun hasFeatures(r: AccountAuthenticatorResponse?, a: Account?, f: Array<out String>?): Bundle =
        Bundle().apply { putBoolean(AccountManager.KEY_BOOLEAN_RESULT, false) }
}
