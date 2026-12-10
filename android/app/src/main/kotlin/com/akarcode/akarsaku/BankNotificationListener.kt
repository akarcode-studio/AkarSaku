package com.akarcode.akarsaku

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

// Hanya menyimpan notifikasi dari app m-banking ke antrean lokal; parsing
// dilakukan di Dart saat app dibuka. Antrean dikosongkan setiap diambil.
class BankNotificationListener : NotificationListenerService() {
    private val lastText = HashMap<String, String>()

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (sbn.packageName !in PACKAGES) return
        val extras = sbn.notification.extras
        val text = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString() ?: return
        // Notifikasi yang sama sering diposting ulang (update) — abaikan.
        if (lastText.put(sbn.key, text) == text) return
        enqueue(
            applicationContext,
            JSONObject()
                .put("package", sbn.packageName)
                .put("text", text)
                .put("at", sbn.postTime),
        )
    }

    companion object {
        val PACKAGES = setOf("com.bca", "id.co.bri.brimo", "com.jago.digitalBanking")
        private const val PREFS = "akarsaku_bank_notif"
        private const val KEY = "queue"
        private const val MAX = 50
        private val lock = Any()

        private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        fun enqueue(c: Context, item: JSONObject) = synchronized(lock) {
            val old = JSONArray(prefs(c).getString(KEY, "[]"))
            val next = JSONArray()
            for (i in maxOf(0, old.length() - MAX + 1) until old.length()) next.put(old.get(i))
            next.put(item)
            prefs(c).edit().putString(KEY, next.toString()).apply()
        }

        fun drain(c: Context): String = synchronized(lock) {
            val json = prefs(c).getString(KEY, "[]") ?: "[]"
            prefs(c).edit().remove(KEY).apply()
            json
        }
    }
}
