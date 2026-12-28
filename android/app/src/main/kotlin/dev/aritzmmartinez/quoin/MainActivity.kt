package dev.aritzmmartinez.quoin

import android.os.Build
import android.os.Bundle
import android.view.View
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Immersive mode for the system navigation bar only; the status bar stays.
// Done here because none of Flutter's SystemUiMode values fits: `manual`
// brings the hidden bar back on any touch on Android, and `immersiveSticky`
// hides the status bar as well. A swipe from the edge shows the navigation
// bar as a transient overlay.
// A FragmentActivity because the phone's unlock prompt (local_auth's
// BiometricPrompt) is a fragment.
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Edge to edge: Flutter draws under both system bars.
        WindowCompat.setDecorFitsSystemWindows(window, false)
        // The Flutter view is the fragment's, made after onCreate; its
        // container hands the adjusted insets down to it.
        keepNavigationBarInset(findViewById(android.R.id.content))
        hideNavigationBar()
        // Recents shows a blank card instead of a snapshot of the portfolio.
        // Not FLAG_SECURE: that would block every screenshot, also adb's and
        // the store listing's. Below API 33 there is no such switch.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
    }

    // The API level decides the bottom bar before the first frame (opaque, with
    // no backdrop blur, up to Android 12L); a channel of its own instead of
    // a plugin for one number.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.aritzmmartinez.quoin/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "sdkInt") result.success(Build.VERSION.SDK_INT) else result.notImplemented()
            }
    }

    // Android shows the bar again after another app, a dialog or the
    // keyboard, so hide it whenever the window regains focus.
    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) hideNavigationBar()
    }

    private fun hideNavigationBar() {
        WindowCompat.getInsetsController(window, window.decorView).apply {
            systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            hide(WindowInsetsCompat.Type.navigationBars())
        }
    }

    // A hidden bar reports a zero inset, so Flutter's padding and viewPadding
    // would let the floating bar sit where the transient bar appears (3-button
    // navigation) or on the gesture handle. Hand Flutter the inset the bar has
    // when shown, so the UI keeps clear of it either way.
    private fun keepNavigationBarInset(container: View) {
        ViewCompat.setOnApplyWindowInsetsListener(container) { view, insets ->
            val navigationBars = WindowInsetsCompat.Type.navigationBars()
            val adjusted = WindowInsetsCompat.Builder(insets)
                .setInsets(navigationBars, insets.getInsetsIgnoringVisibility(navigationBars))
                .build()
            ViewCompat.onApplyWindowInsets(view, adjusted)
        }
    }
}
