package com.margelo.nitro.nitrocookies

import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.webkit.CookieManager
import androidx.annotation.Keep
import com.facebook.proguard.annotations.DoNotStrip
import com.margelo.nitro.core.Promise
import java.net.HttpURLConnection
import java.net.URL
import java.text.ParseException
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/** HybridNitroCookies - Android implementation of cookie management */
@DoNotStrip
@Keep
class NitroCookies : HybridNitroCookiesSpec() {

  /** Convert Cookie struct to Set-Cookie header string */
  private fun toRFC6265String(cookie: Cookie): String {
    val parts = mutableListOf<String>()

    parts.add("${cookie.name}=${cookie.value}")

    cookie.path?.let { parts.add("Path=$it") }

    cookie.domain?.let { parts.add("Domain=$it") }

    // Expires attribute (convert ISO 8601 to RFC 1123)
    cookie.expires?.takeIf { it.isNotEmpty() }?.let {
      parts.add("Expires=${rfc1123Formatter.get()!!.format(parseExpires(it))}")
    }

    if (cookie.secure == true) {
      parts.add("Secure")
    }

    if (cookie.httpOnly == true) {
      parts.add("HttpOnly")
    }

    return parts.joinToString("; ")
  }

  private fun parseExpires(expires: String): Date {
    val (dateTime, fraction, offset) = iso8601Pattern.matchEntire(expires)?.destructured
      ?: throw invalidExpires(expires)
    val milliseconds = fraction.take(3).padEnd(3, '0')
    val zone = if (offset == "Z") "+0000" else offset.replace(":", "")
    return try {
      strictIso8601Formatter.get()!!.parse("$dateTime.$milliseconds$zone")
    } catch (e: ParseException) {
      null
    } ?: throw invalidExpires(expires)
  }

  private fun invalidExpires(expires: String) =
    Exception("PARSE_ERROR: Cookie expires '$expires' is not an ISO 8601 date and time with a timezone")

  /** Parse a Set-Cookie header string into Cookie struct */
  private fun createCookieData(setCookieHeader: String, url: URL): Cookie? {
    val parts = setCookieHeader.split(";").map { it.trim() }
    if (parts.isEmpty()) return null

    val nameValue = parts[0].split("=", limit = 2)
    if (nameValue.size != 2) return null

    val name = nameValue[0].trim()
    val value = nameValue[1].trim()

    var path: String? = null
    var domain: String? = null
    var expires: String? = null
    var secure: Boolean? = null
    var httpOnly: Boolean? = null

    for (i in 1 until parts.size) {
      val part = parts[i]
      when {
        part.startsWith("Path=", ignoreCase = true) -> {
          path = part.substring(5).trim()
        }

        part.startsWith("Domain=", ignoreCase = true) -> {
          domain = part.substring(7).trim()
        }

        part.startsWith("Expires=", ignoreCase = true) -> {
          val expiresRFC = part.substring(8).trim()
          try {
            val date = rfc1123Formatter.get()!!.parse(expiresRFC)
            date?.let { expires = iso8601Formatter.get()!!.format(it) }
          } catch (e: Exception) {
            // Invalid date, skip
          }
        }

        part.equals("Secure", ignoreCase = true) -> {
          secure = true
        }

        part.equals("HttpOnly", ignoreCase = true) -> {
          httpOnly = true
        }
      }
    }

    if (path == null) path = "/"
    if (domain == null) domain = url.host

    return Cookie(
      name = name,
      value = value,
      path = path,
      domain = domain,
      version = null,
      expires = expires,
      secure = secure,
      httpOnly = httpOnly
    )
  }

  /** Check if cookie domain matches or is subdomain of URL host Similar to iOS isMatchingDomain */
  private fun isMatchingDomain(cookieDomain: String, urlHost: String): Boolean {
    if (cookieDomain == urlHost) {
      return true
    }

    // A leading dot denotes domain scope, not glob matching.
    if (cookieDomain.startsWith(".")) {
      val domain = cookieDomain.substring(1)
      return urlHost.endsWith(".$domain") || urlHost == domain
    }

    return urlHost.endsWith(".$cookieDomain")
  }

  /** Validate that cookie domain matches URL host */
  private fun validateDomain(cookie: Cookie, url: URL) {
    val host = url.host ?: throw Exception("INVALID_URL: URL has no host")
    val cookieDomain = cookie.domain ?: host

    if (!isMatchingDomain(cookieDomain.lowercase(Locale.ROOT), host.lowercase(Locale.ROOT))) {
      throw Exception(
        "DOMAIN_MISMATCH: Cookie domain '$cookieDomain' does not match URL host '$host'"
      )
    }
  }

  /** Control characters other than tab are not valid in a cookie. */
  private fun isForbiddenControl(char: Char) = (char < ' ' && char != '\t') || char == '\u007F'

  /** The cookies of a response header value, and whether every line of the value is one of them. */
  private class ResponseHeaders(val headers: List<String>, val complete: Boolean)

  /** Split a response header value into one string per cookie, without the cookies that contain control characters. */
  private fun responseHeaders(value: String): ResponseHeaders {
    val lines = value.split("\r\n", "\n")
      .map { it.trim(' ', '\t') }
      .filter { it.isNotEmpty() }
    // Such a line can be the rest of the cookie before it, which then lacks its attributes.
    val names = lines
      .filterNot { it.trim(' ', '\t', '\r').isEmpty() }
      .map { it.substringBefore(';').substringBefore('=', "").trim(' ', '\t').lowercase() }
    if (names.any { it.isEmpty() } || names.drop(1).any { it in ATTRIBUTE_NAMES }) {
      return ResponseHeaders(emptyList(), complete = false)
    }
    val headers = lines.filter { it.none(::isForbiddenControl) }
    return ResponseHeaders(headers, complete = headers.size == lines.size)
  }

  /** Reject a field that is not valid in a Set-Cookie string. */
  private fun validateFields(cookie: Cookie, url: URL) {
    val fields = listOfNotNull(cookie.name, cookie.value, cookie.path, cookie.domain ?: url.host)
    if (fields.any { field -> field.any { it == ';' || isForbiddenControl(it) } }) {
      throw Exception(
        "PARSE_ERROR: Cookie name, value, path, and domain cannot contain ';' or control characters"
      )
    }
  }

  /** Validate URL has protocol (http:// or https://) */
  private fun validateURL(urlString: String): URL {
    val url =
      try {
        URL(urlString)
      } catch (e: Exception) {
        throw Exception(
          "INVALID_URL: Invalid URL: '$urlString'. URLs must include protocol (http:// or https://)"
        )
      }

    if (url.protocol != "http" && url.protocol != "https") {
      throw Exception(
        "INVALID_URL: Invalid URL: '$urlString'. URLs must include protocol (http:// or https://)"
      )
    }

    return url
  }

  private fun cookieManagerOrThrow(): CookieManager =
    try {
      CookieManager.getInstance()
    } catch (e: Exception) {
      throw Exception("WEBVIEW_UNAVAILABLE: ${e.message}", e)
    }

  private fun validateListURL(url: String): URL {
    val parsed = validateURL(url)
    if (parsed.host.isNullOrEmpty()) throw Exception("INVALID_URL: URL has no host")
    return parsed
  }

  private fun expirationHeader(identifier: CookieIdentifier, url: URL): String {
    val validName = identifier.name.isNotEmpty() && identifier.name.all {
      it.code in 33..126 && it !in "()<>@,;:\"/[]?={}\\"
    }
    val validPath = identifier.path.startsWith("/") && identifier.path.all {
      it.code in 32..126 && it != ';'
    }
    val domain = identifier.domain?.lowercase(Locale.ROOT)
    val bareDomain = domain?.removePrefix(".")
    val validDomain = bareDomain == null || (bareDomain.isNotEmpty() &&
      !bareDomain.startsWith(".") && !bareDomain.endsWith(".") &&
      bareDomain.all { it in 'a'..'z' || it in '0'..'9' || it == '.' || it == '-' })
    if (!validName || !validPath || !validDomain) {
      throw Exception("PARSE_ERROR: Invalid cookie identifier")
    }
    if (bareDomain != null && !isMatchingDomain(bareDomain, url.host.lowercase(Locale.ROOT))) {
      throw Exception("DOMAIN_MISMATCH: Cookie domain does not match URL host")
    }
    return expirationHeader(identifier.name, identifier.path, domain, url)
  }

  private fun expirationHeader(name: String, path: String, domain: String?, url: URL): String {
    val parts = mutableListOf("$name=", "Path=$path")
    // Omitting Domain preserves host-only scope in Chromium's cookie store.
    domain?.let { parts.add("Domain=$it") }
    parts.add("Max-Age=0")
    parts.add("Expires=Thu, 01 Jan 1970 00:00:00 GMT")
    if (url.protocol == "https") parts.add("Secure")
    return parts.joinToString("; ")
  }

  override fun getListSync(url: String): Array<Cookie> {
    validateListURL(url)
    // CookieManager exposes name/value pairs, not the original scope metadata.
    return getSync(url).map { it.copy(path = null, domain = null) }.toTypedArray()
  }

  override fun getList(url: String, useWebKit: Boolean?): Promise<Array<Cookie>> =
    Promise.async { getListSync(url) }

  override fun getAllList(useWebKit: Boolean?): Promise<Array<Cookie>> = rejectAllStoreQuery("getAllList")

  override fun clearCookieSync(url: String, identifier: CookieIdentifier) {
    val parsed = validateListURL(url)
    val header = expirationHeader(identifier, parsed)
    cookieManagerOrThrow().setCookie(url, header)
  }

  override fun clearCookie(url: String, identifier: CookieIdentifier, useWebKit: Boolean?): Promise<Unit> =
    saved {
      val parsed = validateListURL(url)
      val header = expirationHeader(identifier, parsed)
      awaitOnMainThread<Unit> { continuation ->
        cookieManagerOrThrow().setCookie(url, header) { accepted ->
          if (accepted) continuation.resume(Unit)
          else continuation.resumeWithException(Exception("STORAGE_ERROR: Cookie deletion was rejected"))
        }
      }
    }

  // MARK: - Synchronous Cookie Operations

  /** Get cookies synchronously for a URL */
  override fun getSync(url: String): Array<Cookie> {
    val urlObj = validateURL(url)
    val cookieManager = cookieManagerOrThrow()
    val cookieString = cookieManager.getCookie(url)

    if (cookieString.isNullOrEmpty()) {
      return emptyArray()
    }

    val cookies = mutableListOf<Cookie>()
    val cookiePairs = cookieString.split(";").map { it.trim() }

    for (pair in cookiePairs) {
      val nameValue = pair.split("=", limit = 2)
      if (nameValue.size == 2) {
        cookies.add(
          Cookie(
            name = nameValue[0].trim(),
            value = nameValue[1].trim(),
            path = "/",
            domain = urlObj.host,
            version = null,
            expires = null,
            secure = null,
            httpOnly = null
          )
        )
      }
    }

    return cookies.toTypedArray()
  }

  /** Set a cookie synchronously */
  override fun setSync(url: String, cookie: Cookie): Boolean = setManySync(url, arrayOf(cookie))

  /** Parse and set cookies from Set-Cookie header synchronously */
  override fun setFromResponseSync(url: String, value: String): Boolean {
    validateURL(url)
    val response = responseHeaders(value)
    submit(url, response.headers)
    return response.complete
  }

  /** Clear a specific cookie by name synchronously */
  override fun clearByNameSync(url: String, name: String): Boolean {
    val urlObj = validateURL(url)
    val cookieManager = cookieManagerOrThrow()
    fun isStored() = getSync(url).any { it.name == name }

    if (!isStored()) return false
    // CookieManager does not tell the domain and path of a cookie, so expire every scope that reaches the URL.
    for (domain in domainScopes(urlObj)) {
      for (path in pathScopes(urlObj)) {
        cookieManager.setCookie(url, expirationHeader(name, path, domain, urlObj))
      }
    }
    if (isStored()) throw Exception("STORAGE_ERROR: Cookie '$name' is still stored after deletion")
    return true
  }

  /** Every Domain attribute that a cookie for the URL can have. Null is a host-only cookie. */
  private fun domainScopes(url: URL): List<String?> {
    val host = url.host.lowercase(Locale.ROOT)
    val isIpAddress = host.contains(':') || host.all { it in '0'..'9' || it == '.' }
    if (isIpAddress) return listOf(null)
    return listOf(null) + generateSequence(host) { it.substringAfter('.', "").ifEmpty { null } }
  }

  /** Every Path attribute that matches the URL path: "/a/b" gives "/", "/a", "/a/", and "/a/b". */
  private fun pathScopes(url: URL): List<String> {
    // CookieManager matches the encoded path. java.net.URL keeps the text that the caller passed.
    val path = url.path.ifEmpty { "/" }.replace(unencodedPathText) { Uri.encode(it.value) }
    val directories = path.indices.filter { path[it] == '/' }.flatMap { listOf(path.take(it), path.take(it + 1)) }
    return (directories + path).filter { it.isNotEmpty() }.distinct()
  }

  /**
   * Get the Cookie request-header string synchronously for a URL.
   *
   * CookieManager.getCookie() already returns the value in the format of the
   * 'Cookie' HTTP request header ("name1=value1; name2=value2"), so this is a
   * near pass-through.
   */
  override fun getCookieHeaderSync(url: String): String {
    validateURL(url)
    return cookieManagerOrThrow().getCookie(url) ?: ""
  }

  /** Set multiple cookies synchronously */
  override fun setManySync(url: String, cookies: Array<Cookie>): Boolean {
    submit(url, cookieHeaders(url, cookies))
    return true
  }

  /** Set-Cookie headers for the cookies. Every cookie is validated before any of them is written. */
  private fun cookieHeaders(url: String, cookies: Array<Cookie>): List<String> {
    val urlObj = validateURL(url)
    return cookies.map { cookie ->
      validateDomain(cookie, urlObj)
      validateFields(cookie, urlObj)
      // Chromium rejects a __Host- cookie that has a Domain attribute.
      val defaultDomain = if (cookie.name.startsWith("__Host-", ignoreCase = true)) null else urlObj.host
      toRFC6265String(cookie.copy(path = cookie.path ?: "/", domain = cookie.domain ?: defaultDomain))
    }
  }

  private fun writableCookieManager(): CookieManager =
    cookieManagerOrThrow().apply { setAcceptCookie(true) }

  private fun submit(url: String, headers: List<String>) {
    val cookieManager = writableCookieManager()
    for (header in headers) cookieManager.setCookie(url, header)
  }

  /** Write the headers and return whether CookieManager accepted all of them. */
  private suspend fun write(url: String, headers: List<String>): Boolean {
    val cookieManager = writableCookieManager()
    if (headers.isEmpty()) return true
    return awaitOnMainThread { continuation ->
      var pending = headers.size
      var allAccepted = true
      for (header in headers) {
        cookieManager.setCookie(url, header) { accepted ->
          allAccepted = allAccepted && accepted
          pending -= 1
          if (pending == 0) continuation.resume(allAccepted)
        }
      }
    }
  }

  // MARK: - Asynchronous Cookie Operations

  /** Set a single cookie */
  override fun set(url: String, cookie: Cookie, useWebKit: Boolean?): Promise<Boolean> =
    saved { write(url, cookieHeaders(url, arrayOf(cookie))) }

  /** Set multiple cookies for a URL */
  override fun setMany(url: String, cookies: Array<Cookie>, useWebKit: Boolean?): Promise<Boolean> =
    saved { write(url, cookieHeaders(url, cookies)) }

  /** Get the Cookie request-header string for a URL */
  override fun getCookieHeader(url: String, useWebKit: Boolean?): Promise<String> =
    Promise.async { getCookieHeaderSync(url) }

  /** Get all cookies for a URL */
  override fun get(url: String, useWebKit: Boolean?): Promise<Array<Cookie>> =
    Promise.async { getSync(url) }

  /** Clear all cookies */
  override fun clearAll(useWebKit: Boolean?): Promise<Boolean> =
    saved {
      awaitOnMainThread { continuation ->
        cookieManagerOrThrow().removeAllCookies { removed -> continuation.resume(removed) }
      }
    }

  /** Parse and set cookies from Set-Cookie header */
  override fun setFromResponse(url: String, value: String): Promise<Boolean> =
    saved {
      validateURL(url)
      val response = responseHeaders(value)
      write(url, response.headers) && response.complete
    }

  /** Make HTTP request and get cookies from response */
  override fun getFromResponse(url: String): Promise<Array<Cookie>> {
    return Promise.async {
      val urlObj = validateURL(url)
      val connection = urlObj.openConnection() as HttpURLConnection
      try {
        connection.requestMethod = "GET"
        connection.connect()

        val cookies = mutableListOf<Cookie>()
        val setCookieHeaders = connection.headerFields["Set-Cookie"] ?: emptyList()

        for (header in setCookieHeaders) {
          val cookie = createCookieData(header, urlObj)
          cookie?.let { cookies.add(it) }
        }

        cookies.toTypedArray()
      } catch (e: Exception) {
        throw Exception("NETWORK_ERROR: ${e.message}", e)
      } finally {
        connection.disconnect()
      }
    }
  }

  /** All-store queries are available on Apple platforms; Android rejects them. */
  override fun getAll(useWebKit: Boolean?): Promise<Array<Cookie>> = rejectAllStoreQuery("getAll")

  private fun rejectAllStoreQuery(method: String): Promise<Array<Cookie>> {
    return Promise.async {
      throw Exception("PLATFORM_UNSUPPORTED: $method() is only available on iOS")
    }
  }

  /** Clear specific cookie by name */
  override fun clearByName(url: String, name: String, useWebKit: Boolean?): Promise<Boolean> =
    saved { clearByNameSync(url, name) }

  /** Flush cookies to persistent storage (Android only) */
  override fun flush(): Promise<Unit> {
    return Promise.async {
      val cookieManager = cookieManagerOrThrow()
      cookieManager.flush()
      Unit
    }
  }

  /** Remove session cookies (Android only) */
  override fun removeSessionCookies(): Promise<Boolean> =
    saved {
      awaitOnMainThread { continuation ->
        cookieManagerOrThrow().removeSessionCookies { removed -> continuation.resume(removed) }
      }
    }

  /** CookieManager delivers callbacks on the calling thread's Looper, so start these calls on the main thread. */
  private suspend fun <T> awaitOnMainThread(start: (Continuation<T>) -> Unit): T =
    suspendCoroutine { continuation ->
      Handler(Looper.getMainLooper()).post {
        try {
          start(continuation)
        } catch (error: Exception) {
          continuation.resumeWithException(error)
        }
      }
    }

  /**
   * CookieManager saves changes up to 30 seconds later, and they are lost if the process ends before that.
   * flush() waits for the disk, so do not call it on the main thread.
   */
  private fun <T> saved(change: suspend () -> T): Promise<T> =
    Promise.async { change().also { cookieManagerOrThrow().flush() } }

  companion object : HybridNitroCookiesSpec.Companion {
    private val ATTRIBUTE_NAMES = setOf(
      "domain", "expires", "httponly", "max-age", "partitioned", "path", "priority", "samesite", "secure",
    )

    override fun constructor() = NitroCookies()

    // Android's \d also matches non-ASCII digits.
    private val iso8601Pattern = Regex(
      "([0-9]{4}-[0-9]{2}-[0-9]{2}T(?:[01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9])(?:[.]([0-9]+))?" +
        "(Z|[+](?:(?:0[0-9]|1[0-3]):?[0-5][0-9]|14:?00)|-(?:0[0-9]|1[0-2]):?[0-5][0-9])"
    )

    private val unencodedPathText = Regex("[^!-~]+|[\"<>`{}]")

    private val strictIso8601Formatter = ThreadLocal.withInitial {
      // A lenient formatter reads February 30 as March 2.
      SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSSZ", Locale.US).apply { isLenient = false }
    }

    /** ISO 8601 date formatter for cookie expires (yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ) */
    private val iso8601Formatter = ThreadLocal.withInitial {
      SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ", Locale.US).apply {
        timeZone = TimeZone.getTimeZone("UTC")
      }
    }

    /** RFC 1123 date formatter for Set-Cookie headers (EEE, dd MMM yyyy HH:mm:ss z) */
    private val rfc1123Formatter = ThreadLocal.withInitial {
      SimpleDateFormat("EEE, dd MMM yyyy HH:mm:ss z", Locale.US).apply {
        timeZone = TimeZone.getTimeZone("GMT")
      }
    }
  }
}
