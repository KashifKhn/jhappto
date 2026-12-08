package dev.kashifkhan.jhappto

import android.util.Log

/** Verbose diagnostics only in debug builds; warnings always survive. */
object Logs {
    fun d(tag: String, message: String) {
        if (BuildConfig.DEBUG) Log.d(tag, message)
    }

    fun w(tag: String, message: String) {
        Log.w(tag, message)
    }
}
