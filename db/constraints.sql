CREATE OR REPLACE FUNCTION enforce_competitor_limit() RETURNS trigger AS $$
DECLARE cnt int;
BEGIN
  SELECT COUNT(*) INTO cnt FROM competitor WHERE org_id = NEW.org_id;
  IF cnt >= 3 THEN
    RAISE EXCEPTION 'org % competitor limit (3) reached', NEW.org_id;
  END IF;
  RETURN NEW;
END; $$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS competitor_limit ON competitor;
CREATE TRIGGER competitor_limit BEFORE INSERT ON competitor FOR EACH ROW EXECUTE FUNCTION enforce_competitor_limit();
