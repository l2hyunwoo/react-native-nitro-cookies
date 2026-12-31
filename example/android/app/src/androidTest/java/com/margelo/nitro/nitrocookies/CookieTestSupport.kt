package com.margelo.nitro.nitrocookies

import com.margelo.nitro.core.Promise
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue

internal fun <T> Promise<T>.awaitResult(): T {
  val settled = CountDownLatch(1)
  val results = mutableListOf<Result<T>>()
  then { results.add(Result.success(it)); settled.countDown() }
    .catch { results.add(Result.failure(it)); settled.countDown() }
  assertTrue("Cookie operation did not settle", settled.await(20, TimeUnit.SECONDS))
  assertEquals("Cookie operation settled more than once", 1, results.size)
  return results.single().getOrThrow()
}

internal fun cookie(
  name: String,
  value: String,
  path: String? = null,
  domain: String? = null,
  expires: String? = null,
  secure: Boolean? = null,
) = Cookie(name, value, path, domain, null, expires, secure, null)

/** The error code that an operation fails with, or null when it succeeds. */
internal fun errorCode(operation: () -> Any?): String? =
  runCatching(operation).exceptionOrNull()?.let { it.message?.substringBefore(":") ?: "no message" }
