-- Funciones de storage para Supabase Storage
-- Ejecutar en el contenedor supabase-full-db-motor

-- Función storage.filename (extrae el nombre del archivo)
CREATE OR REPLACE FUNCTION storage.filename(name text)
RETURNS text AS $$
BEGIN
  RETURN split_part(name, '/', array_upper(string_to_array(name, '/'), 1));
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Función storage.foldername (extrae la carpeta)
CREATE OR REPLACE FUNCTION storage.foldername(name text)
RETURNS text AS $$
DECLARE
  parts text[];
  filename text;
  pos int;
BEGIN
  parts := string_to_array(name, '/');
  filename := parts[array_upper(parts, 1)];
  pos := array_position(parts, filename);
  IF pos > 1 THEN
    RETURN array_to_string(parts[1:pos-1], '/');
  ELSE
    RETURN NULL;
  END IF;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Función storage.extension (extrae la extensión)
CREATE OR REPLACE FUNCTION storage.extension(name text)
RETURNS text AS $$
BEGIN
  RETURN split_part(reverse(split_part(name, '.', 1)), '/', 1);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Función storage.search (búsqueda)
CREATE OR REPLACE FUNCTION storage.search(
  prefix text DEFAULT '',
  bucket_id text DEFAULT '',
  limits integer DEFAULT 100,
  levels integer DEFAULT 1,
  offsets integer DEFAULT 0
)
RETURNS TABLE(name text, id bigint, bucket_id text, owner uuid, created_at timestamp, updated_at timestamp) AS $$
BEGIN
  RETURN QUERY
  SELECT o.name, o.id, o.bucket_id, o.owner, o.created_at, o.updated_at
  FROM storage.objects o
  WHERE o.bucket_id = fix_storage_search_bucket(bucket_id)
    AND o.name LIKE prefix || '%'
  ORDER BY o.name
  LIMIT limits
  OFFSET offsets;
END;
$$ LANGUAGE plpgsql STABLE;

-- Función helper para buscar bucket
CREATE OR REPLACE FUNCTION fix_storage_search_bucket(bucket_id text)
RETURNS text AS $$
BEGIN
  IF bucket_id = '' THEN
    RETURN NULL;
  END IF;
  RETURN bucket_id;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Notificar a PostgREST para recargar el esquema
NOTIFY pgrst, 'reload schema';