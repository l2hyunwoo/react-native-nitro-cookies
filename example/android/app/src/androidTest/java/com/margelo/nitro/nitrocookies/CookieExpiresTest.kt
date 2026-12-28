package com.margelo.nitro.nitrocookies

import androidx.test.ext.junit.runners.AndroidJUnit4
import com.margelo.nitro.JNIOnLoad
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class CookieExpiresTest {
  private val cookies = NitroCookies()
  private val url = "https://api.nitro-expires.example/"

  private val set = mapOf<String, (Cookie) -> Any>(
    "setSync" to { cookies.setSync(url, it) },
    "set" to { cookies.set(url, it, false).awaitResult() },
    "setManySync" to { cookies.setManySync(url, arrayOf(it)) },
    "setMany" to { cookies.setMany(url, arrayOf(it), false).awaitResult() },
  )

  private fun names() = cookies.getSync(url).map { it.name }

  @Before
  fun clearStorage() {
    cookies.clearAll(false).awaitResult()
  }

  @Test
  fun timestampsMakePersistentCookies() {
    val accepted = listOf(
      "2099-01-01T00:00:00.000Z",
      "2099-01-01T00:00:00Z",
      "2099-01-01T09:00:00+09:00",
      "2099-01-01T00:00:00.000-05:00",
      "2099-01-01T00:00:00+0900",
      "2099-01-01T00:00:00+14:00",
      "2099-01-01T00:00:00-12:00",
      "2099-01-01T00:00:00.123456Z",
    )
    for ((method, write) in set) for (expires in accepted) {
      cookies.clearAll(false).awaitResult()
      write(cookie("session", "1"))
      write(cookie("persistent", "1", expires = expires))
      cookies.removeSessionCookies().awaitResult()
      assertEquals("$method $expires", listOf("persistent"), names())
    }
  }

  @Test
  fun aPastTimestampRemovesTheCookie() {
    for ((method, write) in set) for (expires in listOf("1600-01-01T00:00:00.000Z", "2001-01-01T00:00:00Z", "2001-01-01T00:00:00.000Z")) {
      write(cookie("name", "1"))
      write(cookie("name", "1", expires = expires))
      assertEquals("$method $expires", emptyList<String>(), names())
    }
  }

  @Test
  fun anEmptyStringMakesASessionCookie() {
    for ((method, write) in set) {
      write(cookie("name", "1", expires = ""))
      assertEquals(method, listOf("name"), names())
      cookies.removeSessionCookies().awaitResult()
      assertEquals(method, emptyList<String>(), names())
    }
  }

  @Test
  fun otherTextFailsWithoutWriting() {
    val rejected = listOf(
      "not a date",
      "2099-01-01",
      "2099-01-01T00:00:00",
      "2099-13-01T00:00:00Z",
      "2099-02-30T00:00:00Z",
      "2099-01-01T25:00:00Z",
      "2099-01-01T00:00:00Z trailing",
      "2099-01-01T00:00:00Z\n",
      "2099-01-01T00:00:00+19:00",
      "2099-01-01T00:00:00-13:00",
      "Thu, 01 Jan 2099 00:00:00 GMT",
    )
    for ((method, write) in set) for (expires in rejected) {
      assertEquals("$method $expires", "PARSE_ERROR", errorCode { write(cookie("name", "1", expires = expires)) })
      assertEquals("$method $expires", emptyList<String>(), names())
    }
  }

  @Test
  fun oneInvalidTimestampStopsTheWholeBatch() {
    val batch = arrayOf(cookie("first", "1"), cookie("second", "1", expires = "not a date"))
    assertEquals("PARSE_ERROR", errorCode { cookies.setManySync(url, batch) })
    assertEquals("PARSE_ERROR", errorCode { cookies.setMany(url, batch, false).awaitResult() })
    assertEquals(emptyList<String>(), names())
  }

  companion object {
    @BeforeClass
    @JvmStatic
    fun loadNitro() { JNIOnLoad.initializeNativeNitro() }
  }
}
