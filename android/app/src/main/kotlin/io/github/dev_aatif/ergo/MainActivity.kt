package io.github.dev_aatif.ergo

import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // The default splash exit shifts the whole window down, briefly
            // moving the tabs behind three-button navigation. Remove the
            // splash in place when Flutter draws its first frame.
            splashScreen.setOnExitAnimationListener { it.remove() }
        }
    }
}
