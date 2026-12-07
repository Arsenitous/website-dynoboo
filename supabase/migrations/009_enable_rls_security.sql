-- ============================================================================
-- DYNOBOO Migration 009: Aktifkan RLS Penuh (Hilangkan Warning UNRESTRICTED)
-- ============================================================================
-- 100% AMAN UNTUK DATABASE:
--   - TIDAK menghapus tabel, TIDAK mengubah struktur kolom,
--     dan TIDAK menghapus/mengubah baris data apa pun.
--   - Hanya mengaktifkan Row Level Security (RLS) dan menutup akses REST publik
--     (anon / authenticated) agar tanda merah UNRESTRICTED & CRITICAL hilang.
--
-- URUTAN WAJIB SEBELUM MENJALANKAN SQL INI:
--   1. Pastikan SUPABASE_SERVICE_ROLE_KEY sudah ditambahkan di:
--      - Vercel -> Project Settings -> Environment Variables
--      - admin/.env.local (jika dijalankan secara lokal)
--   2. Pastikan kode terbaru sudah di-push & selesai deploy di Vercel.
--   (Karena `service_role` otomatis melewati RLS, website admin & bot Telegram
--    tetap berjalan normal setelah SQL ini dijalankan.)
-- ============================================================================

DO $$
DECLARE
  pol RECORD;
  tbl RECORD;
BEGIN
  -- 1. Hapus semua policy lama di schema public (seperti "Allow public all")
  --    supaya tidak ada lagi akses publik terbuka atau warning policy lama.
  FOR pol IN
    SELECT schemaname, tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
  LOOP
    EXECUTE format(
      'DROP POLICY IF EXISTS %I ON %I.%I;',
      pol.policyname,
      pol.schemaname,
      pol.tablename
    );
  END LOOP;

  -- 2. Aktifkan RLS pada semua tabel di schema public dan pasang policy
  --    blokir akses langsung dari role publik (anon & authenticated).
  --    Role `service_role` tetap bebas baca/tulis karena punya hak BYPASSRLS.
  FOR tbl IN
    SELECT schemaname, tablename
    FROM pg_tables
    WHERE schemaname = 'public'
      AND tablename NOT LIKE 'pg_%'
      AND tablename <> 'spatial_ref_sys'
  LOOP
    EXECUTE format(
      'ALTER TABLE %I.%I ENABLE ROW LEVEL SECURITY;',
      tbl.schemaname,
      tbl.tablename
    );
    EXECUTE format(
      'CREATE POLICY "Deny direct public access" ON %I.%I FOR ALL TO anon, authenticated USING (false) WITH CHECK (false);',
      tbl.schemaname,
      tbl.tablename
    );
  END LOOP;
END $$;

-- Verifikasi status RLS semua tabel di schema public (semua harus true)
SELECT tablename, rowsecurity AS rls_enabled
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;

-- Catatan Rollback (jika sewaktu-waktu perlu menonaktifkan kembali):
-- ALTER TABLE public.<nama_tabel> DISABLE ROW LEVEL SECURITY;
