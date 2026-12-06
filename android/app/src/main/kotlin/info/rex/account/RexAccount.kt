package info.rex.account

import android.accounts.Account
import android.accounts.AccountManager
import android.content.Context
import android.os.Bundle

/**
 * Shared device account for Libre Corp apps (design: next/twake/device-account-design.md).
 * Account name = e-mail, password slot = refresh token, authToken(type) = access token cache,
 * userData = issuer / client_id / expires_at / services (JSON). Consumers only need the
 * standard AccountManager API with [ACCOUNT_TYPE].
 */
object RexAccount {
    const val ACCOUNT_TYPE = "info.rex.libre.account"
    const val KEY_ISSUER = "issuer"
    const val KEY_CLIENT_ID = "client_id"
    const val KEY_EXPIRES_AT = "expires_at" // epoch millis of the cached access token
    const val KEY_SERVICES = "services"
    const val TOKEN_TYPE_DEFAULT = "jmap"

    fun accounts(ctx: Context): Array<Account> =
        AccountManager.get(ctx).getAccountsByType(ACCOUNT_TYPE)

    /** Replaces any existing Libre account with the given one. */
    fun put(
        ctx: Context, email: String, refreshToken: String, accessToken: String,
        expiresAt: Long, issuer: String, clientId: String, services: String?,
    ) {
        val am = AccountManager.get(ctx)
        val existing = accounts(ctx)
        var account = existing.firstOrNull { it.name == email }
        existing.filter { it != account }.forEach { removeBlocking(am, it) }
        val userData = Bundle().apply {
            putString(KEY_ISSUER, issuer)
            putString(KEY_CLIENT_ID, clientId)
            putString(KEY_EXPIRES_AT, expiresAt.toString())
            if (services != null) putString(KEY_SERVICES, services)
        }
        if (account == null) {
            account = Account(email, ACCOUNT_TYPE)
            am.addAccountExplicitly(account, refreshToken, userData)
        } else {
            am.setPassword(account, refreshToken)
            for (k in userData.keySet()) am.setUserData(account, k, userData.getString(k))
        }
        am.setAuthToken(account, TOKEN_TYPE_DEFAULT, accessToken)
    }

    fun update(ctx: Context, accessToken: String, refreshToken: String?, expiresAt: Long) {
        val am = AccountManager.get(ctx)
        val account = accounts(ctx).firstOrNull() ?: return
        if (!refreshToken.isNullOrEmpty()) am.setPassword(account, refreshToken)
        am.invalidateAuthToken(ACCOUNT_TYPE, am.peekAuthToken(account, TOKEN_TYPE_DEFAULT))
        am.setAuthToken(account, TOKEN_TYPE_DEFAULT, accessToken)
        am.setUserData(account, KEY_EXPIRES_AT, expiresAt.toString())
    }

    fun removeAll(ctx: Context) {
        val am = AccountManager.get(ctx)
        accounts(ctx).forEach { removeBlocking(am, it) }
    }

    @Suppress("DEPRECATION")
    private fun removeBlocking(am: AccountManager, account: Account) {
        am.removeAccount(account, null, null)
    }
}
