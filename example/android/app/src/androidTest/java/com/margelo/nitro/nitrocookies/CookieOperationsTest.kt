package com.margelo.nitro.nitrocookies

import android.os.Looper
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.margelo.nitro.JNIOnLoad
import com.margelo.nitro.core.Promise
import java.lang.reflect.InvocationTargetException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class CookieOperationsTest {
  private val cookies = NitroCookies()
  private val url = "https://api.nitro-operations.example/account"

  // Every operation runs through both variants, which must behave the same.
  private val get = listOf<(String) -> Array<Cookie>>(
    { cookies.getSync(it) },
    { await(cookies.get(it, false)) },
  )
  private val getCookieHeader = listOf<(String) -> String>(
    { cookies.getCookieHeaderSync(it) },
    { await(cookies.getCookieHeader(it, false)) },
  )
  private val set = listOf<(String, Cookie) -> Boolean>(
    { target, cookie -> cookies.setSync(target, cookie) },
    { target, cookie -> await(cookies.set(target, cookie, false)) },
  )
  private val setMany = listOf<(String, Array<Cookie>) -> Boolean>(
    { target, list -> cookies.setManySync(target, list) },
    { target, list -> await(cookies.setMany(target, list, false)) },
  )
  private val setFromResponse = listOf<(String, String) -> Boolean>(
    { target, value -> cookies.setFromResponseSync(target, value) },
    { target, value -> await(cookies.setFromResponse(target, value)) },
  )
  private val clearByName = listOf<(String, String) -> Boolean>(
    { target, name -> cookies.clearByNameSync(target, name) },
    { target, name -> await(cookies.clearByName(target, name, false)) },
  )

  @Before
  fun clearStorage() {
    await(cookies.clearAll(false))
  }

  @Test
  fun setWritesTheCookieAtItsPath() {
    for (write in set) {
      clearStorage()
      assertTrue(write(url, cookie("root", "1")))
      assertTrue(write(url, cookie("scoped", "a=b", path = "/account")))
      assertEquals(mapOf("root" to "1", "scoped" to "a=b"), stored(url))
      assertEquals(mapOf("root" to "1"), stored("https://api.nitro-operations.example/other"))
    }
  }

  @Test
  fun setSendsSecureAndExpires() {
    for (write in set) {
      clearStorage()
      assertTrue(write(url, cookie("plain", "1")))
      assertTrue(write(url, cookie("secure", "1", secure = true)))
      assertEquals(setOf("plain", "secure"), stored(url).keys)
      assertEquals(setOf("plain"), stored("http://api.nitro-operations.example/account").keys)
      assertTrue(write(url, cookie("plain", "1", expires = "2001-01-01T00:00:00.000Z")))
      assertEquals(setOf("secure"), stored(url).keys)
    }
  }

  @Test
  fun setRejectsAnotherDomainWithoutWriting() {
    for (write in set) {
      clearStorage()
      assertFailure("DOMAIN_MISMATCH: Cookie domain 'elsewhere.example' does not match URL host 'api.nitro-operations.example'") {
        write(url, cookie("session", "1", domain = "elsewhere.example"))
      }
      assertEquals(emptyMap<String, String>(), stored(url))
    }
  }

  @Test
  fun setManyWritesEveryCookie() {
    for (write in setMany) {
      clearStorage()
      assertTrue(write(url, arrayOf(cookie("first", "1"), cookie("second", "2", path = "/account"))))
      assertEquals(mapOf("first" to "1", "second" to "2"), stored(url))
      assertTrue(write(url, emptyArray()))
      assertEquals(2, stored(url).size)
    }
  }

  @Test
  fun setManyWritesNothingWhenOneDomainDoesNotMatch() {
    for (write in setMany) {
      clearStorage()
      assertFailure("DOMAIN_MISMATCH: Cookie domain 'elsewhere.example' does not match URL host 'api.nitro-operations.example'") {
        write(url, arrayOf(cookie("first", "1"), cookie("second", "2", domain = "elsewhere.example")))
      }
      assertEquals(emptyMap<String, String>(), stored(url))
    }
  }

  @Test
  fun setFromResponseWritesOneCookiePerLine() {
    for (write in setFromResponse) {
      clearStorage()
      assertTrue(write(url, "first=1; Path=/\n\n  second=2; Path=/account  \r\nthird=3; Path=/other"))
      assertEquals(mapOf("first" to "1", "second" to "2"), stored(url))
      assertTrue(write(url, ""))
      assertEquals(2, stored(url).size)
    }
  }

  @Test
  fun clearByNameReportsWhetherTheCookieExisted() {
    for (clear in clearByName) {
      clearStorage()
      cookies.setManySync(url, arrayOf(cookie("session", "1"), cookie("session2", "2")))
      assertFalse(clear(url, "sess"))
      assertTrue(clear(url, "session"))
      assertEquals(mapOf("session2" to "2"), stored(url))
      assertFalse(clear(url, "session"))
    }
  }

  @Test
  fun readsReturnTheStoredCookies() {
    for (read in get) assertEquals(0, read(url).size)
    for (read in getCookieHeader) assertEquals("", read(url))
    cookies.setSync(url, cookie("session", "a=b"))
    val expected = Cookie("session", "a=b", "/", "api.nitro-operations.example", null, null, null, null)
    for (read in get) assertEquals(listOf(expected), read(url).toList())
    for (read in getCookieHeader) assertEquals("session=a=b", read(url))
  }

  @Test
  fun invalidUrlsFailWithTheSameMessage() {
    val operations = get.map { read -> { target: String -> read(target); Unit } } +
      getCookieHeader.map { read -> { target: String -> read(target); Unit } } +
      set.map { write -> { target: String -> write(target, cookie("session", "1")); Unit } } +
      setMany.map { write -> { target: String -> write(target, arrayOf(cookie("session", "1"))); Unit } } +
      setFromResponse.map { write -> { target: String -> write(target, "session=1"); Unit } } +
      clearByName.map { clear -> { target: String -> clear(target, "session"); Unit } }
    for (target in listOf("nitro-operations.example", "ftp://nitro-operations.example")) {
      for (operation in operations) {
        assertFailure("INVALID_URL: Invalid URL: '$target'. URLs must include protocol (http:// or https://)") {
          operation(target)
        }
      }
    }
  }

  @Test
  fun cookiesSerializeToSetCookieHeaders() {
    assertEquals("name=value", serialize(cookie("name", "value")))
    assertEquals(
      "name=value; Path=/account; Domain=nitro-operations.example; Expires=Tue, 01 Jan 2030 10:20:30 GMT; Secure; HttpOnly",
      serialize(
        cookie("name", "value", "/account", "nitro-operations.example", "2030-01-01T10:20:30.000Z", secure = true, httpOnly = true)
      ),
    )
    assertEquals(
      "name=value; Expires=Tue, 01 Jan 2030 08:20:30 GMT",
      serialize(cookie("name", "value", expires = "2030-01-01T10:20:30.000+02:00", secure = false, httpOnly = false)),
    )
    assertEquals("name=value", serialize(cookie("name", "value", expires = "not a date")))
  }

  @Test
  fun callbackOperationsSettleOnTheMainThread() {
    val invalid = CookieIdentifier("session", "relative", null)
    val operations = listOf<() -> Promise<*>>(
      { cookies.clearAll(false) },
      { cookies.removeSessionCookies() },
      { cookies.clearCookie(url, CookieIdentifier("session", "/", null), false) },
      { cookies.clearCookie(url, invalid, false) },
    )
    for (operation in operations) {
      val settled = CountDownLatch(1)
      var thread: Thread? = null
      // Listeners attached in this block are in place before the posted work can run.
      InstrumentationRegistry.getInstrumentation().runOnMainSync {
        val record = { thread = Thread.currentThread(); settled.countDown() }
        operation().then { record() }.catch { record() }
        assertEquals("The work must be posted, not run inline", 1L, settled.count)
      }
      assertTrue("Cookie operation did not settle", settled.await(10, TimeUnit.SECONDS))
      assertEquals(Looper.getMainLooper().thread, thread)
    }
  }

  private fun cookie(
    name: String,
    value: String,
    path: String? = null,
    domain: String? = null,
    expires: String? = null,
    secure: Boolean? = null,
    httpOnly: Boolean? = null,
  ) = Cookie(name, value, path, domain, null, expires, secure, httpOnly)

  private fun stored(target: String): Map<String, String> {
    await(cookies.flush())
    return cookies.getSync(target).associate { it.name to it.value }
  }

  // CookieManager hides attributes on read, so check the header itself.
  private fun serialize(cookie: Cookie): String {
    val method = NitroCookies::class.java.getDeclaredMethod("toRFC6265String", Cookie::class.java)
    method.isAccessible = true
    return try {
      method.invoke(cookies, cookie) as String
    } catch (error: InvocationTargetException) {
      throw error.targetException
    }
  }

  private fun assertFailure(message: String, operation: () -> Any) {
    assertEquals(message, assertThrows(Exception::class.java) { operation() }.message)
  }

  private fun <T> await(promise: Promise<T>): T {
    val completed = CountDownLatch(1)
    var result: T? = null
    var error: Throwable? = null
    promise.then { result = it; completed.countDown() }.catch { error = it; completed.countDown() }
    assertTrue("Cookie operation did not settle", completed.await(10, TimeUnit.SECONDS))
    error?.let { throw it }
    @Suppress("UNCHECKED_CAST")
    return result as T
  }

  companion object {
    @BeforeClass
    @JvmStatic
    fun loadNitro() { JNIOnLoad.initializeNativeNitro() }
  }
}
