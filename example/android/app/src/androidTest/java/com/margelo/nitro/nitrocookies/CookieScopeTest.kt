package com.margelo.nitro.nitrocookies

import android.webkit.CookieManager
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.margelo.nitro.JNIOnLoad
import com.margelo.nitro.core.Promise
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import org.junit.Assert.*
import org.junit.Before
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class CookieScopeTest {
  private val cookies = NitroCookies()
  private val url = "https://api.nitro-scope.example/admin"

  @Before
  fun clearStorage() {
    await(cookies.clearAll(false))
    CookieManager.getInstance().setAcceptCookie(true)
  }

  @Test
  fun listsPreserveDuplicatesWithoutInventingScope() {
    set("session=root; Path=/")
    set("session=admin; Path=/admin; Secure; HttpOnly")
    val sync = cookies.getListSync(url)
    val async = await(cookies.getList(url, false))
    for (list in listOf(sync, async)) {
      assertEquals(setOf("root", "admin"), list.map { it.value }.toSet())
      assertEquals(2, list.size)
      for (cookie in list) {
        assertEquals("session", cookie.name)
        assertNull(cookie.domain)
        assertNull(cookie.path)
        assertNull(cookie.secure)
        assertNull(cookie.httpOnly)
        assertNull(cookie.expires)
      }
    }
    assertTrue(cookies.getSync(url).all { it.domain == "api.nitro-scope.example" && it.path == "/" })
    val error = assertThrows(AssertionError::class.java) { await(cookies.getAllList(false)) }
    assertTrue(error.cause!!.message!!.startsWith("PLATFORM_UNSUPPORTED:"))
  }

  @Test
  fun deletingOnePathPreservesSiblingsAndIsIdempotent() {
    set("session=root; Path=/")
    set("session=admin; Path=/admin; Secure; HttpOnly")
    set("session=adjacent; Path=/administrator")
    await(cookies.clearCookie(url, CookieIdentifier("session", "/admin", null), false))
    assertEquals(listOf("root"), cookies.getListSync(url).map { it.value })
    assertEquals(setOf("root", "adjacent"), cookies.getListSync("https://api.nitro-scope.example/administrator").map { it.value }.toSet())
    await(cookies.clearCookie(url, CookieIdentifier("session", "/admin", null), false))
    assertEquals(listOf("root"), cookies.getListSync(url).map { it.value })
    cookies.clearCookieSync(url, CookieIdentifier("session", "/", null))
    await(cookies.flush())
    assertTrue(cookies.getListSync(url).isEmpty())
  }

  @Test
  fun deletingOneDomainPreservesOtherDomains() {
    set("session=parent; Domain=.nitro-scope.example; Path=/")
    set("session=child; Domain=api.nitro-scope.example; Path=/")
    set("session=host; Path=/")
    await(cookies.clearCookie(url, CookieIdentifier("session", "/", ".nitro-scope.example"), false))
    assertEquals(setOf("child", "host"), cookies.getListSync(url).map { it.value }.toSet())
    cookies.clearCookieSync(url, CookieIdentifier("session", "/", "api.nitro-scope.example"))
    await(cookies.flush())
    assertEquals(listOf("host"), cookies.getListSync(url).map { it.value })
    await(cookies.clearCookie(url, CookieIdentifier("session", "/", null), false))
    assertTrue(cookies.getListSync(url).isEmpty())
  }

  @Test
  fun deletionAcceptsSpacesInPaths() {
    set("session=root; Path=/")
    val identifier = CookieIdentifier("session", "/with space", null)
    cookies.clearCookieSync(url, identifier)
    await(cookies.flush())
    await(cookies.clearCookie(url, identifier, false))
    assertEquals(listOf("root"), cookies.getListSync(url).map { it.value })
  }

  @Test
  fun invalidSelectorsDoNotMutateStorage() {
    set("session=kept; Path=/")
    val identifiers = listOf(
      CookieIdentifier("session; injected=x", "/", null),
      CookieIdentifier("session", "/; Domain=elsewhere.example", null),
      CookieIdentifier("session", "relative", null),
      CookieIdentifier("session", "/", "elsewhere.example"),
      CookieIdentifier("session", "/", "..nitro-scope.example"),
      CookieIdentifier("session\r\n", "/", null),
    )
    for (identifier in identifiers) {
      assertThrows(Exception::class.java) { cookies.clearCookieSync(url, identifier) }
      assertThrows(AssertionError::class.java) { await(cookies.clearCookie(url, identifier, false)) }
    }
    assertThrows(Exception::class.java) { cookies.clearCookieSync("https:///", CookieIdentifier("session", "/", null)) }
    assertEquals(listOf("kept"), cookies.getListSync(url).map { it.value })
  }

  @Test
  fun invalidCookieFieldsAreRejected() {
    set("session=kept; Path=/")
    val valid = cookie("valid", "1", "/")
    val invalid = listOf(
      cookie("path-domain", "1", "/; Domain=elsewhere.example"),
      cookie("path-secure", "1", "/; Secure"),
      cookie("path-expires", "1", "/; Expires=Thu, 01 Jan 1970 00:00:00 GMT"),
      cookie("path-max-age", "1", "/; Max-Age=0"),
      cookie("value-domain", "1; Domain=elsewhere.example", "/"),
      cookie("value-secure", "1; Secure", "/"),
      cookie("name-secure=1; Secure; x", "1", "/"),
    )
    val accepted = mutableListOf<String>()
    for (cookie in invalid) {
      val calls = mapOf(
        "setSync" to { cookies.setSync(url, cookie) },
        "setManySync" to { cookies.setManySync(url, arrayOf(valid, cookie)) },
        "set" to { await(cookies.set(url, cookie, false)) },
        "setMany" to { await(cookies.setMany(url, arrayOf(valid, cookie), false)) },
      )
      for ((name, call) in calls) {
        val error = runCatching { call() }.exceptionOrNull()
        val message = (error?.cause ?: error)?.message
        if (message?.startsWith("PARSE_ERROR:") != true) accepted.add("$name ${cookie.name}: $message")
      }
    }
    await(cookies.flush())
    val stored = "https=${cookies.getCookieHeaderSync(url)} | http=${cookies.getCookieHeaderSync(url.replace("https", "http"))}"
    assertEquals("https=session=kept | http=session=kept", stored)
    assertEquals(emptyList<String>(), accepted)
  }

  @Test
  fun controlCharactersInCookieFieldsAreRejected() {
    val url = "https://api.nitro-a.com/q/r"
    val secure = { name: String, value: String, path: String ->
      Cookie(name, value, path, "nitro-a.com", null, null, true, false)
    }
    val valid = Cookie("valid", "1", "/", null, null, null, true, false)
    val invalid = mutableListOf<Pair<String, Cookie>>()
    for (code in (0..31) - 9 + 127) {
      for (text in listOf("v${code.toChar()}", "v${code.toChar()}w")) {
        invalid.add(url to secure(text, "1", "/p"))
        invalid.add(url to secure("n", text, "/p"))
        invalid.add(url to secure("n", "1", "/$text"))
      }
    }
    // The URL host is the default domain, and java.net.URL keeps control characters in it.
    for (host in listOf("api.nitro\n-a.com", "api.nitro-a\r.com")) {
      invalid.add("https://$host/q/r" to Cookie("n", "1", "/p", null, null, null, true, false))
    }
    val failures = mutableListOf<String>()
    for ((target, cookie) in invalid) {
      val calls = mapOf(
        "setSync" to { cookies.setSync(target, cookie) },
        "setManySync" to { cookies.setManySync(target, arrayOf(valid, cookie)) },
        "set" to { await(cookies.set(target, cookie, false)) },
        "setMany" to { await(cookies.setMany(target, arrayOf(valid, cookie), false)) },
      )
      for ((name, call) in calls) {
        val error = runCatching { call() }.exceptionOrNull()
        val message = (error?.cause ?: error)?.message
        val stored = listOf(url, "http://api.nitro-a.com/q/r", "https://api.nitro-a.com/p", "http://api.nitro-a.com/p")
          .mapNotNull { CookieManager.getInstance().getCookie(it) }
        if (message?.startsWith("PARSE_ERROR:") != true || stored.isNotEmpty()) {
          failures.add("$name $target $cookie: $message, stored $stored".map { if (it < ' ') "<${it.code}>" else "$it" }.joinToString(""))
          await(cookies.clearAll(false))
        }
      }
    }
    assertEquals("${failures.size} failures", "", failures.take(12).joinToString("\n"))
  }

  @Test
  fun responseCookiesWithControlCharactersAreSkipped() {
    val url = "https://api.nitro-a.com/q/r"
    val attributes = "; Path=/; Domain=nitro-a.com; Secure"
    val writes = listOf<(String) -> Boolean>(
      { cookies.setFromResponseSync(url, it) },
      { await(cookies.setFromResponse(url, it)) },
    )
    val failures = mutableListOf<String>()
    for (code in (0..31) - 9 - 10 + 127) {
      val char = code.toChar()
      for (invalid in listOf(
        "n=v$char$attributes", "n=v${char}w$attributes", "n$char=v$attributes", "${char}n=v$attributes",
        "n=v; Path=/$char; Domain=nitro-a.com; Secure", "n=v; Path=/; Domain=nitro-a.com$char; Secure",
      )) {
        for (write in writes) {
          await(cookies.clearAll(false))
          assertTrue(write("a=1$attributes\n$invalid\r\nb=2$attributes"))
          await(cookies.flush())
          val stored = listOf(url, "http://api.nitro-a.com/q/r").map { CookieManager.getInstance().getCookie(it) }
          if (stored != listOf("a=1; b=2", null)) failures.add("$code ${invalid.replace(char, '?')}: $stored")
        }
      }
    }
    assertEquals("${failures.size} failures", "", failures.take(12).joinToString("\n"))
  }

  @Test
  fun responseCookiesKeepTheirLineBreaksAndTabs() {
    val url = "https://api.nitro-a.com/"
    val attributes = "; Path=/; Secure"
    for (header in listOf(
      "a=1$attributes\nb=2$attributes",
      "a=1$attributes\r\nb=2$attributes",
      "a=1$attributes\r\nb=2$attributes\r\n",
      "\r\na=1$attributes\r\n\r\n b=2$attributes \r",
      "a=1\t;\tPath=/;\tSecure\t\n\tb=2$attributes",
    )) {
      await(cookies.clearAll(false))
      assertTrue(cookies.setFromResponseSync(url, header))
      await(cookies.flush())
      assertEquals(header, "a=1; b=2", CookieManager.getInstance().getCookie(url))
      assertNull(header, CookieManager.getInstance().getCookie("http://api.nitro-a.com/"))
    }
  }

  @Test
  fun tabsInCookieFieldsAreNotRejected() {
    val url = "https://api.nitro-a.com/p"
    for (text in listOf("v\t", "v\tw")) {
      for (cookie in listOf(
        Cookie(text, "1", "/p", "nitro-a.com", null, null, true, false),
        Cookie("n", text, "/p", "nitro-a.com", null, null, true, false),
        Cookie("n", "1", "/p/$text", "nitro-a.com", null, null, true, false),
      )) {
        await(cookies.clearAll(false))
        assertTrue(cookies.setSync(url, cookie))
        await(cookies.flush())
        // WebView trims a tab at the end, and some versions do not store one in the middle.
        val stored = cookies.getListSync(url).map { it.name to it.value }
        assertTrue("$cookie $stored", stored.isEmpty() || stored == listOf(cookie.name.trim() to cookie.value.trim()))
        if (text == "v\t" && cookie.path == "/p") assertEquals(1, stored.size)
        assertNull(CookieManager.getInstance().getCookie("http://api.nitro-a.com/p"))
      }
    }
  }

  @Test
  fun validCookieFieldsAreStoredUnchanged() {
    for (value in listOf("", "a,b", "a, b=c", "a=b==", "\"a b\"", "{\"a\":1}", "a%3Bb")) {
      assertTrue(cookies.setSync(url, cookie("session", value, "/")))
      await(cookies.flush())
      assertEquals(listOf(value), cookies.getListSync(url).map { it.value })
    }
  }

  private fun cookie(name: String, value: String, path: String) =
    Cookie(name, value, path, null, null, null, false, true)

  private fun set(header: String) {
    val completed = CountDownLatch(1)
    var accepted = false
    InstrumentationRegistry.getInstrumentation().runOnMainSync {
      CookieManager.getInstance().setCookie(url, header) {
        accepted = it
        completed.countDown()
      }
    }
    assertTrue(completed.await(10, TimeUnit.SECONDS))
    assertTrue("Cookie write rejected: $header", accepted)
  }

  private fun <T> await(promise: Promise<T>): T {
    val completed = CountDownLatch(1)
    var result: T? = null
    var error: Throwable? = null
    promise.then { result = it; completed.countDown() }.catch { error = it; completed.countDown() }
    assertTrue("Cookie operation did not settle", completed.await(10, TimeUnit.SECONDS))
    error?.let { throw AssertionError("Cookie operation rejected", it) }
    @Suppress("UNCHECKED_CAST")
    return result as T
  }

  companion object {
    @BeforeClass
    @JvmStatic
    fun loadNitro() { JNIOnLoad.initializeNativeNitro() }
  }
}
