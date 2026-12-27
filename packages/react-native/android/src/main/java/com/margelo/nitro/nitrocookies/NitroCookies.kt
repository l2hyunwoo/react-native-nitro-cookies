package com.margelo.nitro.nitrocookies

import android.os.Handler
import android.os.Looper
import android.webkit.CookieManager
import androidx.annotation.Keep
import com.facebook.proguard.annotations.DoNotStrip
import com.margelo.nitro.core.Promise
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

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
    cookie.expires?.let { expiresISO ->
      try {
        val normalizedISO = if (expiresISO.endsWith("Z")) {
          expiresISO.dropLast(1) + "+00:00"
        } else {
          expiresISO
        }
        val date = iso8601Formatter.get()!!.parse(normalizedISO)
        date?.let {
          val expiresRFC = rfc1123Formatter.get()!!.format(it)
          parts.add("Expires=$expiresRFC")
        }
      } catch (e: Exception) {
        // Invalid date format, skip expires
      }
    }

    if (cookie.secure == true) {
      parts.add("Secure")
    }

    if (cookie.httpOnly == true) {
      parts.add("HttpOnly")
    }

    return parts.joinToString("; ")
  }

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

  /** Split a response header value into one string per cookie, without the cookies that contain control characters. */
  private fun responseHeaders(value: String): List<String> =
    value.split("\n")
      .map { it.trimEnd('\r') } // A CR before the LF belongs to the line break.
      .filter { it.none(::isForbiddenControl) }
      .map { it.trim() }
      .filter { it.isNotEmpty() }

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
    val parts = mutableListOf("${identifier.name}=", "Path=${identifier.path}")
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

  override fun clearCookie(url: String, identifier: CookieIdentifier, useWebKit: Boolean?): Promise<Unit> {
    val promise = Promise<Unit>()
    Handler(Looper.getMainLooper()).post {
      try {
        val parsed = validateListURL(url)
        val header = expirationHeader(identifier, parsed)
        cookieManagerOrThrow().setCookie(url, header) { accepted ->
          if (accepted) promise.resolve(Unit)
          else promise.reject(Exception("STORAGE_ERROR: Cookie deletion was rejected"))
        }
      } catch (error: Exception) {
        promise.reject(error)
      }
    }
    return promise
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
  override fun setSync(url: String, cookie: Cookie): Boolean {
    val urlObj = validateURL(url)
    validateDomain(cookie, urlObj)
    validateFields(cookie, urlObj)

    val cookieWithDefaults =
      cookie.copy(path = cookie.path ?: "/", domain = cookie.domain ?: urlObj.host)

    val cookieManager = cookieManagerOrThrow()
    cookieManager.setAcceptCookie(true)

    val setCookieString = toRFC6265String(cookieWithDefaults)
    cookieManager.setCookie(url, setCookieString)

    return true
  }

  /** Parse and set cookies from Set-Cookie header synchronously */
  override fun setFromResponseSync(url: String, value: String): Boolean {
    validateURL(url)
    val cookieManager = cookieManagerOrThrow()
    cookieManager.setAcceptCookie(true)

    for (header in responseHeaders(value)) {
      cookieManager.setCookie(url, header)
    }

    return true
  }

  /** Clear a specific cookie by name synchronously */
  override fun clearByNameSync(url: String, name: String): Boolean {
    val urlObj = validateURL(url)
    val cookieManager = cookieManagerOrThrow()

    val cookieString = cookieManager.getCookie(url)
    val cookies = cookieString?.split(";")?.map { it.trim() } ?: emptyList()
    val found = cookies.any { it.startsWith("$name=") }

    if (found) {
      // Original scope is unknown here; this expires only the URL host Domain and root path.
      val expiredCookie =
        "$name=; Path=/; Domain=${urlObj.host}; Expires=Thu, 01 Jan 1970 00:00:00 GMT"
      cookieManager.setCookie(url, expiredCookie)
      return true
    }

    return false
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
    val urlObj = validateURL(url)

    // Validate every cookie before writing so an invalid one does not leave a partial write.
    for (cookie in cookies) {
      validateDomain(cookie, urlObj)
      validateFields(cookie, urlObj)
    }

    val cookieManager = cookieManagerOrThrow()
    cookieManager.setAcceptCookie(true)

    for (cookie in cookies) {
      val cookieWithDefaults =
        cookie.copy(path = cookie.path ?: "/", domain = cookie.domain ?: urlObj.host)
      cookieManager.setCookie(url, toRFC6265String(cookieWithDefaults))
    }

    return true
  }

  // MARK: - Asynchronous Cookie Operations

  /** Set a single cookie */
  override fun set(url: String, cookie: Cookie, useWebKit: Boolean?): Promise<Boolean> {
    return Promise.async {
      val urlObj = validateURL(url)
      validateDomain(cookie, urlObj)
      validateFields(cookie, urlObj)

      val cookieWithDefaults =
        cookie.copy(path = cookie.path ?: "/", domain = cookie.domain ?: urlObj.host)

      val cookieManager = cookieManagerOrThrow()
      cookieManager.setAcceptCookie(true)

      val setCookieString = toRFC6265String(cookieWithDefaults)
      cookieManager.setCookie(url, setCookieString)

      true
    }
  }

  /** Set multiple cookies for a URL */
  override fun setMany(url: String, cookies: Array<Cookie>, useWebKit: Boolean?): Promise<Boolean> {
    return Promise.async {
      val urlObj = validateURL(url)

      // Validate every cookie before writing so an invalid one does not leave a partial write.
      for (cookie in cookies) {
        validateDomain(cookie, urlObj)
        validateFields(cookie, urlObj)
      }

      val cookieManager = cookieManagerOrThrow()
      cookieManager.setAcceptCookie(true)

      for (cookie in cookies) {
        val cookieWithDefaults =
          cookie.copy(path = cookie.path ?: "/", domain = cookie.domain ?: urlObj.host)
        cookieManager.setCookie(url, toRFC6265String(cookieWithDefaults))
      }

      true
    }
  }

  /**
   * Get the Cookie request-header string for a URL.
   *
   * CookieManager.getCookie() already returns the value in the format of the
   * 'Cookie' HTTP request header, so this is a near pass-through.
   */
  override fun getCookieHeader(url: String, useWebKit: Boolean?): Promise<String> {
    return Promise.async {
      validateURL(url)
      cookieManagerOrThrow().getCookie(url) ?: ""
    }
  }

  /** Get all cookies for a URL */
  override fun get(url: String, useWebKit: Boolean?): Promise<Array<Cookie>> {
    return Promise.async {
      val urlObj = validateURL(url)
      val cookieManager = cookieManagerOrThrow()
      val cookieString = cookieManager.getCookie(url)

      if (cookieString.isNullOrEmpty()) {
        return@async emptyArray()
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

      cookies.toTypedArray()
    }
  }

  /** Clear all cookies */
  override fun clearAll(useWebKit: Boolean?): Promise<Boolean> {
    val promise = Promise<Boolean>()
    Handler(Looper.getMainLooper()).post {
      try {
        val cookieManager = cookieManagerOrThrow()
        cookieManager.removeAllCookies { removed -> promise.resolve(removed) }
      } catch (e: Exception) {
        promise.reject(e)
      }
    }
    return promise
  }

  /** Parse and set cookies from Set-Cookie header */
  override fun setFromResponse(url: String, value: String): Promise<Boolean> {
    return Promise.async {
      val urlObj = validateURL(url)
      val cookieManager = cookieManagerOrThrow()
      cookieManager.setAcceptCookie(true)

      for (header in responseHeaders(value)) {
        cookieManager.setCookie(url, header)
      }

      true
    }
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
  override fun clearByName(url: String, name: String, useWebKit: Boolean?): Promise<Boolean> {
    return Promise.async {
      val urlObj = validateURL(url)
      val cookieManager = cookieManagerOrThrow()

      val cookieString = cookieManager.getCookie(url)
      val cookies = cookieString?.split(";")?.map { it.trim() } ?: emptyList()
      val found = cookies.any { it.startsWith("$name=") }

      if (found) {
        // Original scope is unknown here; this expires only the URL host Domain and root path.
        val expiredCookie =
          "$name=; Path=/; Domain=${urlObj.host}; Expires=Thu, 01 Jan 1970 00:00:00 GMT"
        cookieManager.setCookie(url, expiredCookie)
        true
      } else {
        false
      }
    }
  }

  /** Flush cookies to persistent storage (Android only) */
  override fun flush(): Promise<Unit> {
    return Promise.async {
      val cookieManager = cookieManagerOrThrow()
      cookieManager.flush()
      Unit
    }
  }

  /** Remove session cookies (Android only) */
  override fun removeSessionCookies(): Promise<Boolean> {
    val promise = Promise<Boolean>()
    Handler(Looper.getMainLooper()).post {
      try {
        val cookieManager = cookieManagerOrThrow()
        cookieManager.removeSessionCookies { removed -> promise.resolve(removed) }
      } catch (e: Exception) {
        promise.reject(e)
      }
    }
    return promise
  }

  companion object : HybridNitroCookiesSpec.Companion {
    override fun constructor() = NitroCookies()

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
