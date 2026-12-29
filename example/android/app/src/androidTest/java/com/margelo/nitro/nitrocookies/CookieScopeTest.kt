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
          assertFalse(write("a=1$attributes\n$invalid\r\nb=2$attributes"))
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
      "\r\na=1$attributes\r\n\r\n b=2$attributes \r\n",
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

  @Test
  fun responseWritesKeepOnlyCookiesForTheResponseHost() {
    val cases = listOf(
      Triple("https://api.nitro-a.com/", "id=1; Domain=nitro-a.com", "https://nitro-a.com/") to "id=1",
      Triple("https://api.nitro-a.com/", "id=1; Domain=.NITRO-a.com", "https://nitro-a.com/") to "id=1",
      Triple("https://nitro-a.com/", "id=1; Domain=nitro-b.com", "https://nitro-b.com/") to null,
      Triple("https://nitro-a.com/", "id=1; Domain=api.nitro-a.com", "https://api.nitro-a.com/") to null,
      Triple("https://nitro-a.com/", "id=1; Domain=com", "https://nitro-b.com/") to null,
      Triple("https://nitro-a.co.uk/", "id=1; Domain=co.uk", "https://nitro-b.co.uk/") to null,
      Triple("http://127.0.0.1/", "id=1; Domain=127.0.0.1", "http://127.0.0.1/") to "id=1",
      Triple("http://[::1]/", "id=1", "http://[::1]/") to "id=1",
      Triple("https://nitro-a.com/", "id=1; Domain=127.0.0.1", "http://127.0.0.1/") to null,
      Triple("https://nitro-a.com/", "id=1; Domain=::1", "http://[::1]/") to null,
      Triple("https://nitro-a.com/", "id=1; Domain=[::1]", "http://[::1]/") to null,
      Triple("http://127.0.0.1/", "id=1; Domain=127.0.0.2", "http://127.0.0.2/") to null,
      Triple("http://127.0.0.1/", "id=1; Domain=0.0.1", "http://127.0.0.1/") to null,
      Triple("https://nitro-a.com/", "a=1\nb=2; Domain=nitro-b.com\nc=3; Domain=nitro-a.com", "https://nitro-a.com/") to "a=1; c=3",
    )
    val writes = listOf<Pair<String, (String, String) -> Boolean>>(
      "setFromResponseSync" to { url, header -> cookies.setFromResponseSync(url, header) },
      "setFromResponse" to { url, header -> await(cookies.setFromResponse(url, header)) },
    )
    for ((name, write) in writes) {
      for ((input, expected) in cases) {
        val (url, header, requestUrl) = input
        await(cookies.clearAll(false))
        // Only the async method learns that CookieManager rejected a cookie.
        val everyCookieStored = expected != null && !header.contains("nitro-b.com")
        assertEquals("$name $header", everyCookieStored || name.endsWith("Sync"), write(url, header))
        await(cookies.flush())
        assertEquals(header, expected, CookieManager.getInstance().getCookie(requestUrl))
        if (requestUrl != url && expected == null) assertNull(header, CookieManager.getInstance().getCookie(url))
      }
    }
  }

  @Test
  fun structuredWritesIgnoreDomainCaseAndSkipPublicSuffixes() {
    // (URL, domain argument, URL to read) to the header value; null means that nothing is stored.
    val cases = listOf(
      Triple("https://nitro-a.com/", null, "https://nitro-a.com/") to "id=1",
      Triple("https://api.nitro-a.com/", "nitro-a.com", "https://nitro-a.com/") to "id=1",
      Triple("https://api.nitro-a.com/", ".nitro-a.com", "https://nitro-a.com/") to "id=1",
      Triple("http://localhost:3000/", "localhost", "http://localhost/") to "id=1",
      Triple("http://127.0.0.1/", "127.0.0.1", "http://127.0.0.1/") to "id=1",
      Triple("http://intranet/", "intranet", "http://intranet/") to "id=1",
      Triple("https://api.nitro-a.com/", "Nitro-A.com", "https://nitro-a.com/") to "id=1",
      Triple("https://API.Nitro-A.com/", "nitro-a.com", "https://nitro-a.com/") to "id=1",
      // CookieManager does not store a public suffix or part of an address.
      Triple("https://nitro-a.com/", "com", "https://nitro-b.com/") to null,
      Triple("https://nitro-a.co.uk/", "co.uk", "https://nitro-b.co.uk/") to null,
      Triple("http://127.0.0.1/", "0.0.1", "http://127.0.0.1/") to null,
    )
    for ((name, write) in structuredWrites()) {
      for ((input, expected) in cases) {
        val (url, domain, requestUrl) = input
        val step = "$name $url $domain"
        await(cookies.clearAll(false))
        try {
          assertEquals(step, expected != null || name.endsWith("Sync"), write(url, cookie(domain)))
        } catch (error: Throwable) {
          throw AssertionError(step, error)
        }
        await(cookies.flush())
        assertEquals(step, expected, CookieManager.getInstance().getCookie(requestUrl))
        assertEquals(step, expected, CookieManager.getInstance().getCookie(url))
      }
    }
  }

  @Test
  fun structuredWritesRejectOtherDomains() {
    val cases = listOf(
      "https://nitro-a.com/" to "nitro-b.com",
      "https://nitro-a.com/" to "NITRO-B.com",
      "https://nitro-a.com/" to "api.nitro-a.com",
      "https://notnitro-a.com/" to "nitro-a.com",
      "http://127.0.0.1/" to "127.0.0.2",
      "https://nitro-a.com/" to "127.0.0.1",
    )
    for ((name, write) in structuredWrites()) {
      for ((url, domain) in cases) {
        val error = assertThrows("$name $url $domain", Throwable::class.java) { write(url, cookie(domain)) }
        assertTrue("$name $error", (error.cause ?: error).message!!.contains("DOMAIN_MISMATCH:"))
      }
    }
  }

  @Test
  fun invalidFieldsAreRejectedForEveryDomainForm() {
    val url = "https://api.nitro-a.co.uk/"
    val cases = listOf(
      null to "PARSE_ERROR:",
      "NITRO-A.co.uk" to "PARSE_ERROR:",
      ".nitro-a.co.uk" to "PARSE_ERROR:",
      ".CO.UK" to "PARSE_ERROR:",
      "nitro-b.co.uk" to "DOMAIN_MISMATCH:",
      ".NITRO-B.co.uk" to "DOMAIN_MISMATCH:",
      "nitro-a.co.uk; Path=/x" to "DOMAIN_MISMATCH:",
    )
    for ((domain, error) in cases) {
      for (invalid in listOf(
        httpOnlyCookie("id; Domain=co.uk", domain),
        httpOnlyCookie("id", domain, value = "1; Domain=co.uk"),
        httpOnlyCookie("id", domain, path = "/; Domain=co.uk"),
      )) {
        for ((name, write) in structuredWrites()) {
          assertNothingStored("$name $invalid", url, error) { write(url, invalid) }
        }
      }
    }
  }

  @Test
  fun setManyStoresNothingWhenOneCookieIsInvalid() {
    val url = "https://api.nitro-a.co.uk/"
    val valid = httpOnlyCookie("valid", ".NITRO-A.co.uk")
    val field = httpOnlyCookie("field", "Nitro-A.co.uk", value = "1; Domain=co.uk")
    val domain = httpOnlyCookie("domain", ".nitro-b.co.uk")
    val cases = listOf(
      arrayOf(field, valid, valid) to "PARSE_ERROR:",
      arrayOf(valid, field, valid) to "PARSE_ERROR:",
      arrayOf(valid, valid, field) to "PARSE_ERROR:",
      arrayOf(domain, valid, valid) to "DOMAIN_MISMATCH:",
      arrayOf(valid, domain, valid) to "DOMAIN_MISMATCH:",
      arrayOf(valid, valid, domain) to "DOMAIN_MISMATCH:",
      // Android reports the first invalid cookie.
      arrayOf(valid, field, domain) to "PARSE_ERROR:",
      arrayOf(valid, domain, field) to "DOMAIN_MISMATCH:",
    )
    for ((list, error) in cases) {
      val step = list.joinToString { it.name }
      assertNothingStored("setManySync $step", url, error) { cookies.setManySync(url, list) }
      assertNothingStored("setMany $step", url, error) { await(cookies.setMany(url, list, false)) }
    }
  }

  @Test
  fun httpOnlyCookiesAcceptDomainsOfTheUrlHost() {
    val cases = listOf("nitro-a.com", ".nitro-a.com", "NITRO-A.com", ".Nitro-A.COM")
    for (url in listOf("https://api.nitro-a.com/", "https://API.Nitro-A.com/")) {
      for (domain in cases) {
        for ((name, write) in structuredWrites()) {
          val step = "$name $url $domain"
          await(cookies.clearAll(false))
          assertTrue(step, write(url, httpOnlyCookie("id", domain)))
          await(cookies.flush())
          assertEquals(step, "id=1", CookieManager.getInstance().getCookie("https://nitro-a.com/"))
          assertEquals(step, "id=1", CookieManager.getInstance().getCookie("https://other.nitro-a.com/"))
        }
      }
    }
  }

  /** Expects the write to fail with [error] and to leave only the cookie that was already stored. */
  private fun assertNothingStored(step: String, url: String, error: String, write: () -> Boolean) {
    await(cookies.clearAll(false))
    assertTrue(cookies.setSync(url, httpOnlyCookie("kept", null)))
    val thrown = assertThrows(step, Throwable::class.java) { write() }
    val message = (thrown.cause ?: thrown).message
    assertTrue("$step: $message", message?.contains(error) == true)
    await(cookies.flush())
    assertEquals(step, "kept=1", CookieManager.getInstance().getCookie(url))
    assertNull(step, CookieManager.getInstance().getCookie("https://nitro-b.co.uk/"))
  }

  private fun httpOnlyCookie(name: String, domain: String?, value: String = "1", path: String = "/") =
    Cookie(name, value, path, domain, null, null, false, true)

  private fun structuredWrites() = listOf<Pair<String, (String, Cookie) -> Boolean>>(
    "setSync" to { url, cookie -> cookies.setSync(url, cookie) },
    "setManySync" to { url, cookie -> cookies.setManySync(url, arrayOf(cookie)) },
    "set" to { url, cookie -> await(cookies.set(url, cookie, false)) },
    "setMany" to { url, cookie -> await(cookies.setMany(url, arrayOf(cookie), false)) },
  )

  private fun cookie(domain: String?) = Cookie(
    name = "id", value = "1", path = "/", domain = domain, version = null, expires = null, secure = false, httpOnly = false
  )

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
