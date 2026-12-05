import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const allowedServices: Record<string, { category: string; price: number }> = {
  "Classic Cut": { category: "Barbering", price: 250 },
  "Skin Fade": { category: "Barbering", price: 350 },
  "Beard Trim & Line-up": { category: "Barbering", price: 150 },
  "Cut + Beard": { category: "Barbering", price: 400 },
  "Kids Cut": { category: "Barbering", price: 200 },
  "Hot Towel Shave": { category: "Barbering", price: 300 },
  "Braids & Twists": { category: "Beauty", price: 800 },
  "Wash, Blow-dry & Style": { category: "Beauty", price: 300 },
  "Gel Manicure": { category: "Beauty", price: 350 },
  "Pedicure": { category: "Beauty", price: 300 },
  "Facial Glow": { category: "Beauty", price: 600 },
  "Makeup — Day or Evening": { category: "Beauty", price: 800 },
  "Lash Extensions": { category: "Beauty", price: 900 },
  "Hair Colour": { category: "Beauty", price: 1200 },
  "Manicure + Pedicure": { category: "Beauty", price: 550 },
  "Full Glam Package": { category: "Beauty", price: 1000 },
};
const allowedStaff = ["First available", "Lead Barber", "Hair Stylist", "Beauty Specialist"];
const allowedTimes = ["09:00","10:00","11:00","12:00","13:00","14:00","15:00","16:00","17:00","18:00"];

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  const respond = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });
  if (req.method !== "POST") return respond({ error: "Method not allowed" }, 405);

  try {
    const body = await req.json();
    const name = String(body.name ?? "").trim();
    const phone = String(body.phone ?? "").trim();
    const service = String(body.service ?? "");
    const item = allowedServices[service];
    const staff = String(body.staff ?? "First available");
    const date = String(body.date ?? "");
    const time = String(body.time ?? "");
    const payment = String(body.payment ?? "Pay at the shop");
    const notes = String(body.notes ?? "").trim();

    if (name.length < 2 || name.length > 70) return respond({ error: "Enter a valid name." }, 400);
    if (!/^[+()\d\s-]{8,20}$/.test(phone)) return respond({ error: "Enter a valid phone number." }, 400);
    if (!item || body.category !== item.category) return respond({ error: "Choose a valid service." }, 400);
    if (!allowedStaff.includes(staff)) return respond({ error: "Choose a valid team member." }, 400);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(date) || date < new Date().toISOString().slice(0, 10)) return respond({ error: "Choose a valid future date." }, 400);
    if (!allowedTimes.includes(time)) return respond({ error: "Choose a valid appointment time." }, 400);
    if (!["Pay at the shop", "M-Pesa (confirm with shop)"].includes(payment)) return respond({ error: "Choose a valid payment preference." }, 400);
    if (notes.length > 300) return respond({ error: "Notes are too long." }, 400);

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const secretKeys = Deno.env.get("SUPABASE_SECRET_KEYS");
    const serviceKey = secretKeys ? JSON.parse(secretKeys).default : Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });
    const { data, error } = await admin.from("bookings").insert({
      customer_name: name,
      phone,
      category: item.category,
      service,
      price: item.price,
      staff,
      appointment_date: date,
      appointment_time: time,
      payment_preference: payment,
      notes,
      status: "Pending",
    }).select("id").single();

    if (error) {
      console.error("Booking insert failed:", error.message);
      return respond({ error: "Could not save booking." }, 500);
    }
    return respond({ ok: true, booking_id: data.id });
  } catch (error) {
    console.error("Invalid booking request:", error);
    return respond({ error: "Invalid booking request." }, 400);
  }
});
