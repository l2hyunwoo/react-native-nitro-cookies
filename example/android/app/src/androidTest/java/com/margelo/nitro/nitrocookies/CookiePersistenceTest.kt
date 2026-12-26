package com.margelo.nitro.nitrocookies

import android.os.Process
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.margelo.nitro.JNIOnLoad
import org.junit.Assert.assertEquals
import org.junit.Assume.assumeTrue
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Each test process runs one phase, because the change must survive the end of the process.
 * `.github/scripts/test-android-persistence.sh` runs the phases in order.
 */
@RunWith(AndroidJUnit4::class)
class CookiePersistenceTest {
  private val cookies = NitroCookies()
  private val url = "https://api.nitro-persist.example/"
  private val expires = "2099-01-01T00:00:00Z"
  private val arguments = InstrumentationRegistry.getArguments()

  @Test
  fun runPhase() {
    val phase = arguments.getString("phase")
    assumeTrue("Runs only from test-android-persistence.sh", phase != null)
    when (phase) {
      "prepare" -> prepare(arguments.getString("stored"))
      "read" -> assertEquals(arguments.getString("expected").orEmpty(), storedNames())
      else -> {
        change(phase!!)
        Process.killProcess(Process.myPid())
      }
    }
  }

  private fun prepare(stored: String?) {
    cookies.clearAll(false).awaitResult()
    when (stored) {
      "persistent" -> cookies.setSync(url, cookie("kept", "1", expires = expires))
      "session" -> cookies.setSync(url, cookie("kept", "1"))
    }
    cookies.flush().awaitResult()
  }

  private fun change(operation: String) {
    when (operation) {
      "nothing" -> {}
      "set" -> cookies.set(url, cookie("kept", "1", expires = expires), false).awaitResult()
      "setMany" -> cookies.setMany(url, arrayOf(cookie("kept", "1", expires = expires)), false).awaitResult()
      "setFromResponse" ->
        cookies.setFromResponse(url, "kept=1; Expires=Thu, 01 Jan 2099 00:00:00 GMT").awaitResult()
      "clearAll" -> cookies.clearAll(false).awaitResult()
      "clearByName" -> cookies.clearByName(url, "kept", false).awaitResult()
      "clearCookie" ->
        cookies.clearCookie(url, CookieIdentifier("kept", "/", "api.nitro-persist.example"), false).awaitResult()
      "removeSessionCookies" -> cookies.removeSessionCookies().awaitResult()
      else -> error("Unknown operation: $operation")
    }
  }

  private fun storedNames() = cookies.getSync(url).joinToString(",") { it.name }

  companion object {
    @BeforeClass
    @JvmStatic
    fun loadNitro() {
      JNIOnLoad.initializeNativeNitro()
    }
  }
}
