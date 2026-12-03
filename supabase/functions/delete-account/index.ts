// Excluir a conta do Sarça: apaga o usuário que chamou. Os registros dele
// na nuvem (public.user_records) saem junto, pela cascata da tabela.
// O que está no celular da pessoa continua lá.
import { createClient } from "npm:@supabase/supabase-js@2";

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json(405, { error: "use POST" });

  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!jwt) return json(401, { error: "sem login" });

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );

  // Confere que o token é de um usuário de verdade (não a chave pública).
  const { data, error } = await admin.auth.getUser(jwt);
  if (error || !data?.user) return json(401, { error: "login inválido" });

  const { error: delError } = await admin.auth.admin.deleteUser(data.user.id);
  if (delError) return json(500, { error: "não foi possível apagar agora" });

  return json(200, { deleted: true });
});
