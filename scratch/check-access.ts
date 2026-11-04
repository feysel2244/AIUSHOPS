import { createClient } from "@supabase/supabase-js";

const SUPABASE_URL = "https://ilqexfieqqktafjimvqo.supabase.co";
const SUPABASE_ANON_KEY = "sb_publishable_OEKz1puusdoPzqIhs7Zxug_nt8uprcP";

const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

async function inspect() {
  // 1. Check existing Admins
  const { data: admins } = await supabase
    .from("profiles")
    .select("id, name, email, is_admin")
    .eq("is_admin", true);

  console.log("=== ADMIN ACCOUNTS IN DATABASE ===");
  if (admins && admins.length > 0) {
    for (const a of admins) {
      console.log(`- ${a.name || "No name"} (${a.email}) [ID: ${a.id}]`);
    }
  } else {
    console.log("No admins found with is_admin = true");
  }

  // 2. Check for non-AIU emails
  const { data: profiles } = await supabase
    .from("profiles")
    .select("id, name, email, created_at");

  console.log("\n=== REGISTERED PROFILES AUDIT ===");
  const nonAiu = (profiles || []).filter(
    (p) =>
      p.email &&
      !p.email.toLowerCase().endsWith("@aiu.edu.my") &&
      !p.email.toLowerCase().endsWith("@student.aiu.edu.my")
  );

  console.log(`Total registered profiles: ${profiles?.length || 0}`);
  if (nonAiu.length > 0) {
    console.log(`Found ${nonAiu.length} non-AIU email(s):`);
    for (const u of nonAiu) {
      console.log(`- ${u.name || "User"} (${u.email}) created at ${u.created_at}`);
    }
  } else {
    console.log("Clean! 100% of registered profiles are official AIU emails.");
  }

  // 3. Check approved shops
  const { data: shops } = await supabase
    .from("shops")
    .select("id, name, status, owner_id, created_at");

  console.log("\n=== SHOPS AUDIT ===");
  const approved = (shops || []).filter((s) => s.status === "approved");
  const pending = (shops || []).filter((s) => s.status === "pending");
  console.log(`Approved shops: ${approved.length}`);
  for (const s of approved) {
    console.log(`- [APPROVED] ${s.name}`);
  }
  console.log(`Pending applications: ${pending.length}`);
  for (const s of pending) {
    console.log(`- [PENDING] ${s.name}`);
  }
}

inspect();
