package com.margelo.nitro.nitrocookies

import androidx.test.ext.junit.runners.AndroidJUnit4
import com.margelo.nitro.JNIOnLoad
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class CookieWriteResultTest {
  private val cookies = NitroCookies()
  private val http = "http://api.nitro-result.example/"
  private val https = "https://api.nitro-result.example/"

  private fun names(url: String) = cookies.getSync(url).map { it.name }.toSet()

  @Before
  fun clearStorage() {
    cookies.clearAll(false).awaitResult()
  }

  @Test
  fun setResolvesFalseWhenTheCookieIsRejected() {
    assertFalse(cookies.set(http, cookie("rejected", "1", secure = true), false).awaitResult())
    assertEquals(emptySet<String>(), names(https))
  }

  @Test
  fun setManyStoresTheOtherCookiesAndResolvesFalse() {
    val batch = arrayOf(cookie("first", "1"), cookie("rejected", "1", secure = true), cookie("last", "1"))
    assertFalse(cookies.setMany(http, batch, false).awaitResult())
    assertEquals(setOf("first", "last"), names(https))
  }

  @Test
  fun setFromResponseStoresTheOtherCookiesAndResolvesFalse() {
    assertFalse(cookies.setFromResponse(http, "first=1\nrejected=1; Secure\nlast=1").awaitResult())
    assertEquals(setOf("first", "last"), names(https))
  }

  @Test
  fun hostPrefixedCookiesAreStoredWithoutADomain() {
    assertTrue(cookies.set(https, cookie("__Host-async", "1", secure = true), false).awaitResult())
    assertTrue(cookies.setMany(https, arrayOf(cookie("__Host-batch", "1", secure = true)), false).awaitResult())
    cookies.setSync(https, cookie("__Host-sync", "1", secure = true))
    assertEquals(setOf("__Host-async", "__Host-batch", "__Host-sync"), names(https))
    assertFalse(cookies.set(https, cookie("__Host-insecure", "1"), false).awaitResult())
  }

  // These hold before and after writes wait for CookieManager.
  @Test
  fun acceptedWritesResolveTrueAndAreReadable() {
    for (index in 1..50) {
      assertTrue(cookies.set(https, cookie("name", "$index"), false).awaitResult())
      assertEquals("$index", cookies.get(https, false).awaitResult().single().value)
    }
    assertTrue(cookies.setMany(https, emptyArray(), false).awaitResult())
    assertTrue(cookies.setFromResponse(https, "").awaitResult())
    assertTrue(cookies.set(https, cookie("name", "1", expires = "2001-01-01T00:00:00.000Z"), false).awaitResult())
    assertEquals(emptySet<String>(), names(https))
  }

  companion object {
    @BeforeClass
    @JvmStatic
    fun loadNitro() { JNIOnLoad.initializeNativeNitro() }
  }
}
