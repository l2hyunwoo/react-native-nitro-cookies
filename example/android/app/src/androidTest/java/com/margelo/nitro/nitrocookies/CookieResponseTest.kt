package com.margelo.nitro.nitrocookies

import androidx.test.ext.junit.runners.AndroidJUnit4
import com.margelo.nitro.JNIOnLoad
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class CookieResponseTest {
  private val cookies = NitroCookies()
  private val url = "https://api.nitro-response.example/"

  private val setFromResponse = mapOf<String, (String) -> Boolean>(
    "setFromResponseSync" to { cookies.setFromResponseSync(url, it) },
    "setFromResponse" to { cookies.setFromResponse(url, it).awaitResult() },
  )

  private fun check(value: String, expected: Boolean, stored: Set<String>) {
    val results = setFromResponse.mapValues { (_, write) ->
      cookies.clearAll(false).awaitResult()
      val result = write(value)
      // getSync leaves out a cookie without a name, so compare the header.
      val header = cookies.getCookieHeaderSync(url).split("; ").filter { it.isNotEmpty() }.toSet()
      result to header
    }
    val input = value.replace("\r", "\\r").replace("\n", "\\n")
    assertEquals(input, setFromResponse.mapValues { expected to stored }, results)
  }

  @Before
  fun clearStorage() {
    cookies.clearAll(false).awaitResult()
  }

  @Test
  fun everyLineIsOneCookie() {
    check("a=1; Path=/\nb=2; Path=/", true, setOf("a=1", "b=2"))
    check("a=1\r\n\r\n  b=2  \r\n", true, setOf("a=1", "b=2"))
    check(
      "a=1; Expires=Thu, 01 Jan 2099 00:00:00 GMT\nb=2; Expires=Fri, 02 Jan 2099 00:00:00 GMT",
      true,
      setOf("a=1", "b=2"),
    )
    check("", true, emptySet())
  }

  @Test
  fun actualLineBreaksCanBeMixed() {
    check("a=1\r\nb=2\nc=3\r\n", true, setOf("a=1", "b=2", "c=3"))
  }

  @Test
  fun reportsMalformedBlankLines() {
    check("a=1\n\r", false, setOf("a=1"))
    check("a=1\n\r\r\nb=2", false, setOf("a=1", "b=2"))
  }

  @Test
  fun aCarriageReturnDoesNotHideASplitAttribute() {
    check("a=1\nSecure\r", false, emptySet())
    check("a=1\nPath=/\r", false, emptySet())
  }

  @Test
  fun rejectsFinalCarriageReturn() {
    check("a=1\r", false, emptySet())
  }

  @Test
  fun rejectsRepeatedFinalCarriageReturns() {
    check("a=1\r\r", false, emptySet())
  }

  @Test
  fun skipsMalformedFinalCookie() {
    check("a=1\r\nb=2\r", false, setOf("a=1"))
  }

  @Test
  fun skipsRepeatedCarriageReturnBeforeLineFeed() {
    check("a=1\nb=2\r\r\nc=3", false, setOf("a=1", "c=3"))
  }

  @Test
  fun skipsEmbeddedCarriageReturn() {
    check("a=1\nb=2\rc=3\nd=4", false, setOf("a=1", "d=4"))
  }

  @Test
  fun skipsTrailingCarriageReturnAfterAttributes() {
    check("a=1\nb=2; Path=/; Secure\r", false, setOf("a=1"))
  }

  @Test
  fun aLineWithoutANameStopsTheWholeValue() {
    for (value in listOf("a=1\ngarbage\nb=2", "a=1\n; Path=/; Secure", "garbage; Path=/a=b", "=value", " =value")) {
      check(value, false, emptySet())
    }
  }

  @Test
  fun aCookieSplitOverSeveralLinesIsNotStored() {
    for (value in listOf("a=1;\n Max-Age=3600; Secure", "a=1\r\npath = /; Secure", "a=1\n\u000C")) {
      check(value, false, emptySet())
    }
    check("path=1; Path=/", true, setOf("path=1"))
  }

  @Test
  fun aLineWithAControlCharacterIsSkippedAndReported() {
    check("a=1\nb=2\u0001; Path=/\nc=3", false, setOf("a=1", "c=3"))
  }

  companion object {
    @BeforeClass
    @JvmStatic
    fun loadNitro() { JNIOnLoad.initializeNativeNitro() }
  }
}
