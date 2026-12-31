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
class CookieClearByNameTest {
  private val cookies = NitroCookies()
  private val url = "https://a.b.nitro-clear.example/account/settings"

  private val clearByName = mapOf<String, (String, String) -> Boolean>(
    "clearByNameSync" to { target, name -> cookies.clearByNameSync(target, name) },
    "clearByName" to { target, name -> cookies.clearByName(target, name, false).awaitResult() },
  )

  private fun values(target: String) = cookies.getSync(target).map { "${it.name}=${it.value}" }.toSet()

  private fun checkRemoved(target: String, name: String, header: String) {
    for ((method, clear) in clearByName) {
      cookies.clearAll(false).awaitResult()
      cookies.setFromResponseSync(target, header)
      assertEquals("$method stored $header", 1, values(target).size)
      assertTrue("$method $header", clear(target, name))
      assertEquals("$method $header", emptySet<String>(), values(target))
    }
  }

  @Before
  fun clearStorage() {
    cookies.clearAll(false).awaitResult()
  }

  @Test
  fun removesACookieInEveryScopeThatReachesTheUrl() {
    for (domain in listOf("", "; Domain=a.b.nitro-clear.example", "; Domain=b.nitro-clear.example", "; Domain=nitro-clear.example")) {
      for (path in listOf("/", "/account", "/account/", "/account/settings")) {
        checkRemoved(url, "session", "session=1$domain; Path=$path; Secure; HttpOnly")
      }
    }
  }

  @Test
  fun removesPrefixedCookies() {
    checkRemoved(url, "__Host-session", "__Host-session=1; Path=/; Secure")
    checkRemoved(url, "__Secure-session", "__Secure-session=1; Path=/account; Domain=nitro-clear.example; Secure")
  }

  @Test
  fun removesCookiesOfLocalHosts() {
    for (target in listOf("http://localhost:8081/account", "http://127.0.0.1:8081/account", "http://10.0.2.2/account")) {
      checkRemoved(target, "session", "session=1; Path=/account")
    }
  }

  @Test
  fun removesCookiesWithEncodedPathsAndMixedCaseHosts() {
    checkRemoved("https://a.nitro-clear.example/a%20b/c?q=/x#/y", "session", "session=1; Path=/a%20b")
    checkRemoved("https://a.nitro-clear.example/a b/c", "session", "session=1; Path=/a%20b")
    checkRemoved("https://a.nitro-clear.example/\uD55C/c", "session", "session=1; Path=/%ED%95%9C")
    checkRemoved("https://A.Nitro-Clear.example/account", "session", "session=1; Path=/account")
    checkRemoved("https://a.nitro-clear.example", "session", "session=1")
    checkRemoved("https://a.nitro-clear.example/account/", "session", "session=1; Path=/account/")
  }

  @Test
  fun removesEveryDuplicateAndNothingElse() {
    for ((method, clear) in clearByName) {
      cookies.clearAll(false).awaitResult()
      cookies.setFromResponseSync(
        url,
        "session=root; Path=/\nsession=account; Path=/account\nsession=parent; Domain=nitro-clear.example; Path=/\n" +
          "session2=keep; Path=/\nSession=keep; Path=/",
      )
      cookies.setFromResponseSync("https://nitro-clear.example/", "session=host-only")
      cookies.setFromResponseSync("https://other.nitro-clear.example/", "session=other")
      assertTrue(method, clear(url, "session"))
      assertEquals(method, setOf("session2=keep", "Session=keep"), values(url))
      assertEquals(method, setOf("session=host-only"), values("https://nitro-clear.example/"))
      assertEquals(method, setOf("session=other"), values("https://other.nitro-clear.example/"))
      assertFalse(method, clear(url, "session"))
    }
  }

  @Test
  fun leavesACookieWhoseValueContinuesTheName() {
    for ((method, clear) in clearByName) {
      cookies.clearAll(false).awaitResult()
      cookies.setFromResponseSync(url, "token=abc=def; Path=/")
      assertFalse(method, clear(url, "token=abc"))
      assertEquals(method, setOf("token=abc=def"), values(url))
    }
  }

  @Test
  fun leavesCookiesThatTheUrlDoesNotReceive() {
    for ((method, clear) in clearByName) {
      cookies.clearAll(false).awaitResult()
      cookies.setFromResponseSync(url, "session=1; Path=/account")
      assertFalse(method, clear("https://a.b.nitro-clear.example/", "session"))
      assertEquals(method, setOf("session=1"), values(url))
    }
  }

  companion object {
    @BeforeClass
    @JvmStatic
    fun loadNitro() { JNIOnLoad.initializeNativeNitro() }
  }
}
