import React, { useEffect, useState } from "react";
import { Platform, Text } from "react-native";
import NitroCookies, { CookieErrorCode } from "@nitro-cookies/react-native";
import { operations } from "./operations";
import type { Inputs, OperationName } from "./operations";

// getFromResponse* make a real GET to this URL; it needs network access.
const inputs: Inputs = {
  url: "https://example.com/account",
  cookie: {
    name: "nitro_smoke",
    value: "smoke",
    path: "/account",
    domain: "example.com",
    secure: true,
  },
  header: "nitro_smoke_header=smoke; Path=/; Secure; HttpOnly",
  useWebKit: false,
};

// Rejections documented in the public JSDoc count as ok.
const documentedRejections: Partial<Record<string, string>> =
  Platform.OS === "android"
    ? {
        getAll: CookieErrorCode.PLATFORM_UNSUPPORTED,
        getAllList: CookieErrorCode.PLATFORM_UNSUPPORTED,
      }
    : {};

const show = (value: unknown) =>
  (JSON.stringify(value) ?? "undefined").slice(0, 300);

async function runSmoke() {
  let pass = 0;
  let fail = 0;
  for (const member of Object.keys(NitroCookies)) {
    const op = operations[member as OperationName];
    let kind = "sync";
    let ok = false;
    let detail: unknown;
    const start = performance.now();
    try {
      if (!op) throw new Error(`no smoke input for ${member}`);
      let result = op.run(inputs);
      if (result instanceof Promise) {
        kind = "async";
        result = await result;
      }
      ok = documentedRejections[member] === undefined;
      detail = result;
    } catch (error) {
      const { code, message } = error as { code?: string; message?: string };
      ok = code !== undefined && documentedRejections[member] === code;
      detail = { code, message: message?.split("\n")[0] };
    }
    const ms = (performance.now() - start).toFixed(1);
    if (ok) pass++;
    else fail++;
    console.log(
      `SMOKE rn ${member} ${kind} ${ok ? "ok" : "fail"} ${ms} ${show(detail)}`,
    );
  }
  console.log(`SMOKE DONE pass=${pass} fail=${fail}`);
}

export default function Smoke() {
  const [status, setStatus] = useState("SMOKE running");
  useEffect(() => {
    runSmoke().then(
      () => setStatus("SMOKE done"),
      (error) => console.log(`SMOKE DONE pass=0 fail=1 ${String(error)}`),
    );
  }, []);
  return <Text style={{ margin: 48 }}>{status}</Text>;
}
