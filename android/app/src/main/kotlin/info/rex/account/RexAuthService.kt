package info.rex.account

import android.app.Service
import android.content.Intent
import android.os.IBinder

class RexAuthService : Service() {
    private lateinit var authenticator: RexAuthenticator
    override fun onCreate() { authenticator = RexAuthenticator(this) }
    override fun onBind(intent: Intent?): IBinder? = authenticator.iBinder
}
