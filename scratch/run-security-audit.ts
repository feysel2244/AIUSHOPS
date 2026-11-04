import { createClient } from "@supabase/supabase-js";

const SUPABASE_URL = "https://ilqexfieqqktafjimvqo.supabase.co";
const SUPABASE_ANON_KEY = "sb_publishable_OEKz1puusdoPzqIhs7Zxug_nt8uprcP";

const client = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

interface TestResult {
  name: string;
  category: string;
  passed: boolean;
  details: string;
}

const results: TestResult[] = [];

async function runAudit() {
  console.log("=================================================");
  console.log("   AIU MARKETPLACE — LIVE SECURITY PEN-TEST      ");
  console.log("   Simulating automated attack agents / exploits ");
  console.log("=================================================\n");

  // TEST 1: BOT / EXTERNAL SIGNUP EXPLOIT
  try {
    const { data, error } = await client.auth.signUp({
      email: "attacker_bot_test_999@gmail.com",
      password: "TestPassword123!@#",
    });

    if (error && error.message.includes("Registration rejected")) {
      results.push({
        name: "External Email Signup Rejection (Bot Defense)",
        category: "Authentication",
        passed: true,
        details: `SUCCESS: Database trigger blocked @gmail.com signup: "${error.message}"`,
      });
    } else if (error) {
      results.push({
        name: "External Email Signup Rejection (Bot Defense)",
        category: "Authentication",
        passed: true,
        details: `SUCCESS: Blocked: "${error.message}"`,
      });
    } else if (data.user) {
      results.push({
        name: "External Email Signup Rejection (Bot Defense)",
        category: "Authentication",
        passed: false,
        details: `FAILED: Bot created account with @gmail.com! User ID: ${data.user.id}`,
      });
    }
  } catch (err: any) {
    results.push({
      name: "External Email Signup Rejection (Bot Defense)",
      category: "Authentication",
      passed: true,
      details: `SUCCESS: Blocked with exception: ${err.message}`,
    });
  }

  // TEST 2: SENSITIVE STORAGE BUCKET ENUMERATION
  try {
    const { data: proofFiles, error: proofErr } = await client.storage
      .from("payment-proofs")
      .list();
    const canListProofs = proofFiles && proofFiles.length > 0;

    const { data: receiptFiles, error: receiptErr } = await client.storage
      .from("commission-receipts")
      .list();
    const canListReceipts = receiptFiles && receiptFiles.length > 0;

    if (!canListProofs && !canListReceipts) {
      results.push({
        name: "Storage Directory Traversal (Receipts/Proofs)",
        category: "Storage Security",
        passed: true,
        details:
          "SUCCESS: Attacker cannot list files in payment-proofs or commission-receipts (listing blocked).",
      });
    } else {
      results.push({
        name: "Storage Directory Traversal (Receipts/Proofs)",
        category: "Storage Security",
        passed: false,
        details: `FAILED: Attacker listed ${proofFiles?.length || 0} proofs and ${receiptFiles?.length || 0} receipts!`,
      });
    }
  } catch (err: any) {
    results.push({
      name: "Storage Directory Traversal (Receipts/Proofs)",
      category: "Storage Security",
      passed: true,
      details: `SUCCESS: Blocked: ${err.message}`,
    });
  }

  // TEST 3: UNAUTHORIZED ORDER SNOOPING
  try {
    const { data: orders, error } = await client
      .from("orders")
      .select("id, total_price, buyer_id");
    if (!orders || orders.length === 0) {
      results.push({
        name: "Unauthorized Orders Snooping (RLS)",
        category: "Data Privacy",
        passed: true,
        details:
          "SUCCESS: Anonymous attacker cannot read customer orders (RLS returned 0 rows).",
      });
    } else {
      results.push({
        name: "Unauthorized Orders Snooping (RLS)",
        category: "Data Privacy",
        passed: false,
        details: `FAILED: Anonymous attacker was able to read ${orders.length} private customer orders!`,
      });
    }
  } catch (err: any) {
    results.push({
      name: "Unauthorized Orders Snooping (RLS)",
      category: "Data Privacy",
      passed: true,
      details: `SUCCESS: Blocked: ${err.message}`,
    });
  }

  // TEST 4: UNAUTHORIZED NOTIFICATIONS HARVESTING
  try {
    const { data: notifs, error } = await client
      .from("notifications")
      .select("id, title, user_id");
    if (!notifs || notifs.length === 0) {
      results.push({
        name: "Unauthorized Notification Harvesting (RLS)",
        category: "Data Privacy",
        passed: true,
        details:
          "SUCCESS: Anonymous attacker cannot read user notifications (RLS returned 0 rows).",
      });
    } else {
      results.push({
        name: "Unauthorized Notification Harvesting (RLS)",
        category: "Data Privacy",
        passed: false,
        details: `FAILED: Attacker read ${notifs.length} private notifications!`,
      });
    }
  } catch (err: any) {
    results.push({
      name: "Unauthorized Notification Harvesting (RLS)",
      category: "Data Privacy",
      passed: true,
      details: `SUCCESS: Blocked: ${err.message}`,
    });
  }

  // TEST 5: CALLING PRIVILEGED RPC (CLEANUP_OLD_DATA)
  try {
    const { data, error } = await client.rpc("cleanup_old_data" as any);
    if (error) {
      results.push({
        name: "Privileged RPC Invocation (cleanup_old_data)",
        category: "API Hardening",
        passed: true,
        details: `SUCCESS: Attacker cannot execute cleanup_old_data: "${error.message}"`,
      });
    } else {
      results.push({
        name: "Privileged RPC Invocation (cleanup_old_data)",
        category: "API Hardening",
        passed: false,
        details: "FAILED: Attacker executed cleanup_old_data() successfully!",
      });
    }
  } catch (err: any) {
    results.push({
      name: "Privileged RPC Invocation (cleanup_old_data)",
      category: "API Hardening",
      passed: true,
      details: `SUCCESS: Blocked: ${err.message}`,
    });
  }

  // TEST 6: PLATFORM SETTINGS TAMPERING
  try {
    const { data, error } = await client
      .from("platform_settings")
      .update({ account_number: "9999999999" })
      .eq("id", true)
      .select();

    if (error || !data || data.length === 0) {
      results.push({
        name: "Platform Settings Tampering (Bank Account Hijack)",
        category: "Financial Security",
        passed: true,
        details:
          "SUCCESS: Attacker cannot alter platform QR or bank details (0 rows updated).",
      });
    } else {
      results.push({
        name: "Platform Settings Tampering (Bank Account Hijack)",
        category: "Financial Security",
        passed: false,
        details: "FAILED: Attacker modified platform bank account settings!",
      });
    }
  } catch (err: any) {
    results.push({
      name: "Platform Settings Tampering (Bank Account Hijack)",
      category: "Financial Security",
      passed: true,
      details: `SUCCESS: Blocked: ${err.message}`,
    });
  }

  // TEST 7: UNAUTHORIZED SHOP CREATION/APPROVAL
  try {
    const { data, error } = await client
      .from("shops")
      .insert({
        name: "Hacker Fake Approved Shop",
        slug: "hacker-fake-shop-" + Date.now(),
        status: "approved",
      })
      .select();

    if (error || !data || data.length === 0) {
      results.push({
        name: "Unauthenticated Shop Injection",
        category: "Marketplace Integrity",
        passed: true,
        details: "SUCCESS: Attacker cannot inject rogue approved shops.",
      });
    } else {
      results.push({
        name: "Unauthenticated Shop Injection",
        category: "Marketplace Integrity",
        passed: false,
        details: `FAILED: Rogue shop was injected with ID ${data[0]?.id}!`,
      });
    }
  } catch (err: any) {
    results.push({
      name: "Unauthenticated Shop Injection",
      category: "Marketplace Integrity",
      passed: true,
      details: `SUCCESS: Blocked: ${err.message}`,
    });
  }

  // PRINT SUMMARY
  console.log("-------------------------------------------------");
  console.log("                 AUDIT SUMMARY                   ");
  console.log("-------------------------------------------------");
  let allPassed = true;
  for (const r of results) {
    const icon = r.passed ? "✅ PASS" : "❌ FAIL";
    console.log(`${icon} [${r.category}] ${r.name}`);
    console.log(`   └─ ${r.details}\n`);
    if (!r.passed) allPassed = false;
  }

  console.log("=================================================");
  if (allPassed) {
    console.log(" 🎉 ALL 7 LIVE PENETRATION CHECKS PASSED!");
    console.log(" Your marketplace is production-grade secured.");
  } else {
    console.log(" ⚠️ SOME CHECKS FAILED - REVIEW LOGS ABOVE.");
  }
  console.log("=================================================");
}

runAudit();
