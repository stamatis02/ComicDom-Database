-- #####################################################################
-- ##  ΜΕΡΟΣ Α: ΔΟΜΗ ΒΑΣΗΣ ΔΕΔΟΜΕΝΩΝ (Ερωτήματα 1.β, 2, 3.1, 3.2)
-- #####################################################################
DROP SCHEMA IF EXISTS public CASCADE;
CREATE SCHEMA public;
SET client_encoding = 'UTF8';

-- ---------------------------------------------------------------------
-- 1. ARTISTS (Καλλιτέχνες)
-- ---------------------------------------------------------------------
CREATE TABLE artists (
    artist_id     SERIAL          PRIMARY KEY,
    name          VARCHAR(150)    NOT NULL UNIQUE,         
    birthplace    VARCHAR(150),
    age           SMALLINT        CHECK (age > 0 AND age < 130),
    art_style     VARCHAR(100)
);
COMMENT ON TABLE  artists IS 'Καλλιτέχνες της έκθεσης';
COMMENT ON COLUMN artists.name IS 'Μοναδικό όνομα καλλιτέχνη (φυσικό κλειδί -> UNIQUE)';

-- ---------------------------------------------------------------------
-- 2. GENRES / ART GROUPS (Ομάδες τέχνης)
-- ---------------------------------------------------------------------
CREATE TABLE genres (
    genre_id      SERIAL          PRIMARY KEY,
    name          VARCHAR(100)    NOT NULL UNIQUE,         
    description   TEXT
);
COMMENT ON TABLE genres IS 'Ομάδες/είδη στα οποία ταξινομούνται τα έργα τέχνης (π.χ. Manga, Superhero Comics)';

-- ---------------------------------------------------------------------
-- 3. ARTWORKS (Έργα τέχνης)
-- ---------------------------------------------------------------------
CREATE TABLE artworks (
    artwork_id      SERIAL         PRIMARY KEY,
    title           VARCHAR(200)   NOT NULL UNIQUE,        -- μοναδικός τίτλος
    artist_id       INTEGER        NOT NULL REFERENCES artists(artist_id)
                                       ON UPDATE CASCADE ON DELETE RESTRICT,
    creation_year   SMALLINT       NOT NULL CHECK (creation_year BETWEEN 1900 AND 2026),
    art_type        VARCHAR(50)    NOT NULL,               -- π.χ. comics, εικονογράφηση, graphic novel, animation
    price           NUMERIC(10,2)  NOT NULL CHECK (price >= 0)
);
COMMENT ON TABLE artworks IS 'Έργα τέχνης -- κάθε έργο ανήκει σε έναν καλλιτέχνη';
COMMENT ON COLUMN artworks.art_type IS 'Τύπος τέχνης (π.χ. comics, εικονογράφηση, graphic novel, animation)';

CREATE INDEX idx_artworks_artist   ON artworks(artist_id);
CREATE INDEX idx_artworks_art_type ON artworks(art_type);

-- ---------------------------------------------------------------------
-- 4. ARTWORK_GENRES  
-- ---------------------------------------------------------------------
CREATE TABLE artwork_genres (
    artwork_id   INTEGER NOT NULL REFERENCES artworks(artwork_id) ON DELETE CASCADE,
    genre_id     INTEGER NOT NULL REFERENCES genres(genre_id)     ON DELETE CASCADE,
    PRIMARY KEY (artwork_id, genre_id)
);
COMMENT ON TABLE artwork_genres IS 'Σύνδεση Έργων-Ομάδων τέχνης (Μ:Ν)';

-- ---------------------------------------------------------------------
-- 5. CUSTOMERS (Πελάτες)
-- ---------------------------------------------------------------------
CREATE TABLE customers (
    customer_id   SERIAL          PRIMARY KEY,
    name          VARCHAR(150)    NOT NULL UNIQUE,          -- μοναδικό όνομα πελάτη
    address       VARCHAR(250),
    total_spent   NUMERIC(12,2)   NOT NULL DEFAULT 0 CHECK (total_spent >= 0),
    is_sponsor    BOOLEAN         NOT NULL DEFAULT FALSE    -- TRUE όταν total_spent υπερβεί τα 100.000 €
);
COMMENT ON TABLE  customers IS 'Πελάτες της έκθεσης';
COMMENT ON COLUMN customers.total_spent IS 'Συνολικό ποσό που έχει ξοδέψει ο πελάτης -- ενημερώνεται αυτόματα από trigger στον πίνακα purchases';
COMMENT ON COLUMN customers.is_sponsor  IS 'Τίτλος "Χορηγός": ανατίθεται αυτόματα (trigger) όταν total_spent > 100.000 €';

-- ---------------------------------------------------------------------
-- 6. CUSTOMER_ARTIST_PREFERENCES  
-- ---------------------------------------------------------------------
CREATE TABLE customer_artist_preferences (
    customer_id  INTEGER NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    artist_id    INTEGER NOT NULL REFERENCES artists(artist_id)     ON DELETE CASCADE,
    PRIMARY KEY (customer_id, artist_id)
);
COMMENT ON TABLE customer_artist_preferences IS 'Προτιμήσεις πελατών για καλλιτέχνες (Μ:Ν)';

-- ---------------------------------------------------------------------
-- 7. CUSTOMER_GENRE_PREFERENCES 
-- ---------------------------------------------------------------------
CREATE TABLE customer_genre_preferences (
    customer_id  INTEGER NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    genre_id     INTEGER NOT NULL REFERENCES genres(genre_id)       ON DELETE CASCADE,
    PRIMARY KEY (customer_id, genre_id)
);
COMMENT ON TABLE customer_genre_preferences IS 'Προτιμήσεις πελατών για ομάδες τέχνης (Μ:Ν)';

-- ---------------------------------------------------------------------
-- 8. PURCHASES 
-- ---------------------------------------------------------------------
CREATE TABLE purchases (
    purchase_id    SERIAL         PRIMARY KEY,
    artwork_id     INTEGER        NOT NULL UNIQUE             -- ένα έργο πωλείται ΜΟΝΟ μία φορά
                                  REFERENCES artworks(artwork_id) ON DELETE RESTRICT,
    customer_id    INTEGER        NOT NULL
                                  REFERENCES customers(customer_id) ON DELETE RESTRICT,
    purchase_price NUMERIC(10,2)  NOT NULL CHECK (purchase_price >= 0),
    purchase_date  TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP
);
COMMENT ON TABLE purchases IS
  'Καταγραφή αγορών έργων τέχνης από πελάτες. Το UNIQUE(artwork_id) εξασφαλίζει ότι ένα '
  'έργο πωλείται μία και μόνο φορά -- άρα ένα έργο είναι "διαθέσιμο" αν δεν εμφανίζεται εδώ. '
  'Το AFTER INSERT trigger στον πίνακα αυτό υλοποιεί το ζητούμενο του Ερωτήματος 3.1.';

CREATE INDEX idx_purchases_customer ON purchases(customer_id);

-- ---------------------------------------------------------------------
-- 9. SPONSORS 
-- ---------------------------------------------------------------------
CREATE TABLE sponsors (
    sponsor_log_id  SERIAL        PRIMARY KEY,
    customer_name   VARCHAR(150)  NOT NULL,
    message         VARCHAR(50)   NOT NULL DEFAULT 'Βαθμός 10',
    awarded_at      TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
);
COMMENT ON TABLE sponsors IS
  'Βοηθητικός πίνακας: καταγράφει αυτόματα (μέσω trigger) πότε ένας πελάτης ανακηρύσσεται '
  '"Χορηγός" (όταν το συνολικό ποσό δαπανών του ξεπεράσει τις 100.000 €).';

-- ---------------------------------------------------------------------
-- 10. AUCTION_INVITATIONS 
-- ---------------------------------------------------------------------
CREATE TABLE auction_invitations (
    invitation_id   SERIAL        PRIMARY KEY,
    customer_name   VARCHAR(150)  NOT NULL,
    artist_name     VARCHAR(150)  NOT NULL,
    artwork_title   VARCHAR(200)  NOT NULL,
    artwork_price   NUMERIC(10,2) NOT NULL,
    message         TEXT          NOT NULL,
    generated_at    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
);
COMMENT ON TABLE auction_invitations IS
  'Βοηθητικός πίνακας: αποθηκεύει τα προσωποποιημένα μηνύματα πρόσκλησης για την κλειστή '
  'δημοπρασία, όπως παράγονται από τη ρουτίνα με cursor του Ερωτήματος 3.2.';

CREATE OR REPLACE FUNCTION fn_purchase_update() RETURNS TRIGGER AS $$
DECLARE
    v_new_total     NUMERIC(12,2);
    v_was_sponsor   BOOLEAN;
    v_customer_name VARCHAR(150);
BEGIN
    UPDATE customers
       SET total_spent = total_spent + NEW.purchase_price
     WHERE customer_id = NEW.customer_id
     RETURNING total_spent, is_sponsor, name
       INTO v_new_total, v_was_sponsor, v_customer_name;

    IF v_new_total > 100000 AND NOT v_was_sponsor THEN
        UPDATE customers SET is_sponsor = TRUE WHERE customer_id = NEW.customer_id;

        INSERT INTO sponsors (customer_name, message)
        VALUES (v_customer_name, 'Βαθμός 10');
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_purchase_update ON purchases;
CREATE TRIGGER trg_purchase_update
AFTER INSERT ON purchases
FOR EACH ROW
EXECUTE FUNCTION fn_purchase_update();

COMMENT ON FUNCTION fn_purchase_update IS
  'AFTER INSERT trigger στον πίνακα purchases (απαντά και στο Ερώτημα 3.1): ενημερώνει '
  'customers.total_spent και απονέμει αυτόματα τον τίτλο "Χορηγός" (>100.000€), '
  'καταγράφοντας το μήνυμα "Βαθμός 10" στον πίνακα sponsors.';

-- #####################################################################
-- ##  ΜΕΡΟΣ Β: ΔΕΔΟΜΕΝΑ (Ερώτημα 1.α) -- παράχθηκαν με Python+Faker
-- #####################################################################

SET client_encoding = 'UTF8';

-- ---- ΟΜΑΔΕΣ ΤΕΧΝΗΣ (genres) ----
INSERT INTO genres (genre_id, name, description) VALUES (1, 'Πορτρέτα', 'Έργα που απεικονίζουν πρόσωπα και χαρακτήρες σε στατική στάση');
INSERT INTO genres (genre_id, name, description) VALUES (2, 'Manga', 'Ιαπωνικά κόμικς με χαρακτηριστικό καλλιτεχνικό στυλ');
INSERT INTO genres (genre_id, name, description) VALUES (3, 'manga Shoujo', 'Ιαπωνικά κόμικς με θεματολογία στραμμένη σε νεανικό κοινό');
INSERT INTO genres (genre_id, name, description) VALUES (4, 'Shounen MANGA', 'Ιαπωνικά κόμικς δράσης για νεαρό αντρικό κοινό');
INSERT INTO genres (genre_id, name, description) VALUES (5, 'Superhero Comics', 'Αμερικανικά κόμικς με υπερήρωες');
INSERT INTO genres (genre_id, name, description) VALUES (6, 'Bande Dessinée', 'Κλασικά ευρωπαϊκά (γαλλο-βελγικά) κόμικς');
INSERT INTO genres (genre_id, name, description) VALUES (7, 'Εναλλακτικά', 'Ανεξάρτητες παραγωγές εκτός κυρίαρχου ρεύματος');
INSERT INTO genres (genre_id, name, description) VALUES (8, 'Αυτοεκδόσεις', 'Έργα που εξέδωσαν οι ίδιοι οι δημιουργοί τους');
INSERT INTO genres (genre_id, name, description) VALUES (9, 'Graphic Novels', 'Αφηγηματικά εικονογραφημένα μυθιστορήματα μεγάλης έκτασης');
INSERT INTO genres (genre_id, name, description) VALUES (10, 'Webtoons', 'Ψηφιακά κόμικς σε μορφή κάθετου scroll');
INSERT INTO genres (genre_id, name, description) VALUES (11, 'Animation Art', 'Έργα εμπνευσμένα ή προερχόμενα από κινούμενα σχέδια');
INSERT INTO genres (genre_id, name, description) VALUES (12, 'Fantasy Illustration', 'Εικονογραφήσεις φανταστικών κόσμων και πλασμάτων');
INSERT INTO genres (genre_id, name, description) VALUES (13, 'Sci-Fi Comics', 'Κόμικς επιστημονικής φαντασίας');
INSERT INTO genres (genre_id, name, description) VALUES (14, 'Noir Comics', 'Κόμικς με σκοτεινή, νουάρ αισθητική');
INSERT INTO genres (genre_id, name, description) VALUES (15, 'Mangaka Spotlight', 'Αφιέρωμα σε ανερχόμενους Ιάπωνες δημιουργούς (mangaka)');
SELECT setval('genres_genre_id_seq', (SELECT MAX(genre_id) FROM genres));

-- ---- ΚΑΛΛΙΤΕΧΝΕΣ (artists) ----
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (1, 'Θρασύβουλος Παλαιολόγος', 'Μεσολόγγι', 27, 'Noir Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (2, 'Tiffany Henson', 'Loganside', 52, 'Graphic Novels');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (3, '中島 裕美子', '板橋区', 61, 'Noir Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (4, 'Adrien Bonneau-Faure', 'Sainte ThérèseBourg', 26, 'Mangaka Spotlight');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (5, 'Ήλια Σεμπέπου', 'Σέρρες', 34, 'Mangaka Spotlight');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (6, 'James Bailey', 'Lindahaven', 58, 'Webtoons');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (7, '山下 治', '小平市', 55, 'Εναλλακτικά');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (8, 'Luce Hervé-Albert', 'Imbert', 70, 'Webtoons');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (9, 'Σελήνη Τσιπλίκωφ', 'Καλαμάτα', 55, 'Noir Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (10, 'Michael Cox', 'Davisshire', 66, 'Sci-Fi Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (11, '遠藤 舞', '三鷹市', 69, 'Αυτοεκδόσεις');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (12, 'Victoire Chauvin Le De Oliveira', 'Voisin-sur-Blanchet', 68, 'Sci-Fi Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (13, 'Φιλομήλα Αργυροπούλου', 'Πάτρα', 57, 'Αυτοεκδόσεις');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (14, 'Carl Williams', 'Lake Cindyfort', 35, 'Πορτρέτα');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (15, '佐々木 翔太', '横浜市港北区', 59, 'Manga');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (16, 'Thomas Bonnin', 'Parentdan', 27, 'Superhero Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (17, 'Μαύρα Κουτσούμπεη', 'Ξάνθη', 72, 'Manga');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (18, 'Zachary Kelley', 'Ballardfurt', 48, 'Πορτρέτα');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (19, '田中 直子', '我孫子市', 72, 'Mangaka Spotlight');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (20, 'Denis Bègue', 'Albert-sur-Barbe', 63, 'Αυτοεκδόσεις');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (21, 'Θεοφίλη Καρολίδου', 'Ιωάννινα', 63, 'Bande Dessinée');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (22, 'Julie Wang', 'Mortonside', 33, 'Εναλλακτικά');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (23, '村上 太一', '足立区', 36, 'Bande Dessinée');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (24, 'Matthieu Lagarde', 'Poirierdan', 42, 'Sci-Fi Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (25, 'Λουκιανός Τσώνης', 'Λευκάδα', 44, 'Fantasy Illustration');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (26, 'Mariah Berger', 'Colinchester', 52, 'Animation Art');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (27, '山田 晃', '白井市', 24, 'Fantasy Illustration');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (28, 'Maurice Blin', 'Perez-sur-Mer', 41, 'Manga');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (29, 'Αστέριος Σκρέκας', 'Έδεσσα', 55, 'Graphic Novels');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (30, 'Tina Barnett', 'Ericmouth', 38, 'Superhero Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (31, '池田 くみ子', '町田市', 49, 'manga Shoujo');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (32, 'Noël Pruvost-Payet', 'Jacquot-sur-Bodin', 76, 'Animation Art');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (33, 'Αντύπας Μαστρογιάννης', 'Σάμος', 65, 'Fantasy Illustration');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (34, 'Chad Patton', 'Williamfurt', 56, 'Superhero Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (35, '松本 修平', '大田区', 21, 'Noir Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (36, 'Bernard Perrier', 'Saint Victoireboeuf', 65, 'Bande Dessinée');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (37, 'Θεοδότη Αρματά', 'Άρτα', 43, 'Αυτοεκδόσεις');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (38, 'Erin Torres', 'Robinfort', 47, 'Manga');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (39, '木村 さゆり', '印旛郡酒々井町', 45, 'Mangaka Spotlight');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (40, 'Emmanuelle-Renée Ferrand', 'Albert', 57, 'Graphic Novels');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (41, 'Δωροθέα Γεροκώστα', 'Ξάνθη', 51, 'Noir Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (42, 'Craig Dorsey', 'Lake Amyton', 27, 'Εναλλακτικά');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (43, '遠藤 里佳', '香取郡多古町', 52, 'Sci-Fi Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (44, 'Aimée Dumont', 'Carpentier-les-Bains', 68, 'Noir Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (45, 'Φαίδων Ζαφείρης', 'Κιλκίς', 58, 'Mangaka Spotlight');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (46, 'Joseph Parrish', 'Torresstad', 51, 'Εναλλακτικά');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (47, '渡辺 直樹', '小笠原村', 78, 'Graphic Novels');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (48, 'Louise Bigot', 'Germain', 36, 'Noir Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (49, 'Λασκαρίνα Περουλάκη', 'Βέροια', 46, 'Webtoons');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (50, 'Kelly Hill', 'Port Jasontown', 50, 'Graphic Novels');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (51, '斉藤 充', '文京区', 53, 'Sci-Fi Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (52, 'Édith Michel', 'Barbier', 21, 'Webtoons');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (53, 'Πραξιτέλης Τολούδης', 'Πάτρα', 34, 'Sci-Fi Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (54, 'Claire Oliver', 'Angelashire', 28, 'Noir Comics');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (55, '木村 浩', '長生郡長南町', 23, 'Fantasy Illustration');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (56, 'Christelle Roussel-Aubry', 'Sainte JeanBourg', 53, 'Mangaka Spotlight');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (57, 'Αμφιθέα Μπενέτου', 'Τρίπολη', 62, 'Manga');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (58, 'Maria Rodriguez', 'Joshualand', 65, 'Webtoons');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (59, '福田 さゆり', '長生郡長柄町', 47, 'Αυτοεκδόσεις');
INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES (60, 'Arthur-Aimé Bouchet', 'Legros', 29, 'Αυτοεκδόσεις');
SELECT setval('artists_artist_id_seq', (SELECT MAX(artist_id) FROM artists));

-- ---- ΕΡΓΑ ΤΕΧΝΗΣ (artworks) ----
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (1, 'Advanced analyzing attitude', 57, 2004, 'comics', 5658.7);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (2, 'Front-line 3rdgeneration function', 30, 2021, 'webtoon', 8368.71);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (3, 'Le plaisir de louer avant-tout', 35, 2025, 'concept art', 3648.62);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (4, 'Vision-oriented logistical portal', 20, 2025, 'webtoon', 4542.0);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (5, 'Le pouvoir de louer sans soucis', 31, 2020, 'animation', 1862.66);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (6, 'Extended radical Local Area Network', 54, 2020, 'comics', 346.33);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (7, 'Optimized systematic capability', 42, 2026, 'animation', 7241.75);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (8, 'Synergized holistic middleware', 60, 2022, 'graphic novel', 8297.51);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (9, 'Synergized eco-centric info-mediaries', 17, 2021, 'animation', 4625.84);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (10, 'Implemented heuristic approach', 53, 2025, 'animation', 5042.65);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (11, 'L''assurance d''avancer en toute tranquilité', 59, 1998, 'graphic novel', 2884.08);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (12, 'L''art de rouler à la pointe', 59, 2022, 'comics', 3974.14);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (13, 'Mandatory dedicated open architecture', 46, 2025, 'graphic novel', 4103.64);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (14, 'Centralized uniform budgetary management', 12, 2017, 'webtoon', 4338.36);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (15, 'Diverse regional capability', 5, 2018, 'εικονογράφηση', 3362.65);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (16, 'Decentralized 5thgeneration capacity', 13, 2016, 'εικονογράφηση', 4072.08);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (17, 'Programmable heuristic policy', 1, 2018, 'comics', 4088.51);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (18, 'L''art d''atteindre vos buts autrement', 35, 2023, 'concept art', 7154.25);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (19, 'Multi-tiered disintermediate time-frame', 16, 2018, 'concept art', 449.7);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (20, 'La liberté de changer de manière sûre', 35, 2025, 'webtoon', 6831.07);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (21, 'Le confort de rouler à l''état pur', 23, 2012, 'comics', 2855.31);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (22, 'Universal needs-based software', 38, 2015, 'animation', 6223.32);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (23, 'Realigned hybrid extranet', 9, 2024, 'εικονογράφηση', 4283.2);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (24, 'Digitized discrete adapter', 9, 2022, 'graphic novel', 805.68);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (25, 'L''assurance de concrétiser vos projets autrement', 43, 2002, 'εικονογράφηση', 7061.77);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (26, 'L''art d''évoluer à l''état pur', 59, 2015, 'graphic novel', 4593.93);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (27, 'Reverse-engineered background conglomeration', 25, 2025, 'εικονογράφηση', 4704.28);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (28, 'Reactive 5thgeneration projection', 13, 2014, 'comics', 8631.48);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (29, 'Profound empowering Graphical User Interface', 25, 2002, 'comics', 7512.51);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (30, 'Sharable multi-state system engine', 42, 2022, 'comics', 278.96);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (31, 'Le pouvoir de louer de manière sûre', 31, 2015, 'webtoon', 2767.86);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (32, 'Focused next generation focus group', 21, 1997, 'animation', 8541.6);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (33, 'Mandatory dedicated hub', 37, 2020, 'εικονογράφηση', 1427.32);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (34, 'Multi-channeled logistical productivity', 34, 2003, 'animation', 5628.92);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (35, 'Persevering neutral workforce', 30, 2025, 'εικονογράφηση', 6122.56);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (36, 'Phased zero tolerance service-desk', 5, 2022, 'graphic novel', 1799.67);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (37, 'Le confort de concrétiser vos projets de manière efficace', 59, 2002, 'comics', 5851.67);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (38, 'Multi-channeled multi-state standardization', 60, 2015, 'animation', 7819.45);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (39, 'Open-source 5thgeneration productivity', 42, 2020, 'animation', 6412.96);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (40, 'Enhanced attitude-oriented framework', 57, 1991, 'εικονογράφηση', 5828.59);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (41, 'Multi-layered needs-based superstructure', 14, 2025, 'εικονογράφηση', 1485.5);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (42, 'Le confort d''avancer de manière efficace', 55, 2022, 'animation', 2491.62);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (43, 'L''avantage d''innover sans soucis', 35, 2026, 'comics', 3479.51);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (44, 'Balanced hybrid implementation', 12, 2012, 'εικονογράφηση', 2407.82);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (45, 'Public-key multi-state workforce', 32, 2016, 'graphic novel', 4235.92);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (46, 'Stand-alone stable complexity', 21, 2023, 'animation', 4029.02);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (47, 'Profound bi-directional artificial intelligence', 34, 2023, 'graphic novel', 7354.56);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (48, 'Le pouvoir de louer à la pointe', 55, 2022, 'εικονογράφηση', 93.91);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (49, 'Fundamental fault-tolerant analyzer', 6, 2019, 'graphic novel', 3007.46);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (50, 'Le confort d''innover en toute tranquilité', 35, 2024, 'comics', 3199.95);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (51, 'L''art d''évoluer autrement', 11, 2012, 'concept art', 6200.06);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (52, 'Le pouvoir de louer de manière sûre #52', 51, 2025, 'εικονογράφηση', 1031.76);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (53, 'Visionary zero-defect monitoring', 46, 2010, 'concept art', 6773.65);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (54, 'La possibilité de rouler plus facilement', 47, 2003, 'concept art', 2687.57);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (55, 'Intuitive needs-based circuit', 18, 2017, 'concept art', 1236.93);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (56, 'L''art d''avancer avant-tout', 51, 2007, 'comics', 8596.14);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (57, 'Le confort d''avancer avant-tout', 11, 1996, 'webtoon', 590.81);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (58, 'Le plaisir d''avancer autrement', 23, 2013, 'webtoon', 5689.27);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (59, 'Fundamental reciprocal framework', 33, 2010, 'graphic novel', 5313.57);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (60, 'Stand-alone bottom-line hardware', 5, 2019, 'concept art', 1494.45);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (61, 'Phased modular capability', 17, 1994, 'comics', 3734.2);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (62, 'Realigned multi-state encryption', 58, 2006, 'animation', 8690.62);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (63, 'Multi-channeled systemic knowledgebase', 4, 2019, 'webtoon', 255.65);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (64, 'Reduced grid-enabled artificial intelligence', 8, 1996, 'webtoon', 5072.55);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (65, 'Cloned zero-defect array', 60, 2020, 'graphic novel', 7028.82);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (66, 'L''assurance d''innover de manière sûre', 39, 2019, 'webtoon', 6442.24);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (67, 'Le confort de louer autrement', 3, 2015, 'animation', 5489.68);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (68, 'L''art de concrétiser vos projets autrement', 39, 2013, 'animation', 8813.05);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (69, 'Intuitive context-sensitive customer loyalty', 57, 1997, 'webtoon', 3398.61);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (70, 'Persistent directional solution', 33, 2006, 'animation', 2662.34);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (71, 'Monitored well-modulated toolset', 53, 2021, 'comics', 6631.71);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (72, 'Monitored incremental website', 28, 2003, 'graphic novel', 6272.94);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (73, 'Le pouvoir d''innover avant-tout', 19, 1997, 'graphic novel', 6922.65);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (74, 'Decentralized foreground flexibility', 21, 1991, 'concept art', 8613.27);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (75, 'Organic empowering circuit', 13, 2025, 'comics', 6509.02);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (76, 'Quality-focused responsive flexibility', 8, 2000, 'concept art', 1148.03);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (77, 'L''art d''évoluer à la pointe', 3, 1998, 'graphic novel', 3218.66);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (78, 'Visionary bottom-line flexibility', 42, 2021, 'comics', 3851.69);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (79, 'Implemented object-oriented knowledgebase', 9, 2012, 'animation', 3487.75);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (80, 'Sharable impactful initiative', 16, 2023, 'webtoon', 2015.11);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (81, 'Ameliorated neutral structure', 9, 2001, 'concept art', 304.33);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (82, 'Managed systematic installation', 46, 2018, 'graphic novel', 7090.11);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (83, 'Le plaisir de concrétiser vos projets à l''état pur', 15, 1991, 'comics', 2527.64);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (84, 'Le pouvoir de louer à l''état pur', 31, 2021, 'graphic novel', 8628.39);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (85, 'Managed analyzing initiative', 9, 1995, 'εικονογράφηση', 4999.19);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (86, 'Up-sized context-sensitive access', 42, 2025, 'graphic novel', 3099.38);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (87, 'Future-proofed next generation standardization', 34, 2010, 'comics', 5937.92);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (88, 'Function-based clear-thinking groupware', 1, 2020, 'animation', 571.76);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (89, 'Le droit de concrétiser vos projets avant-tout', 15, 2022, 'εικονογράφηση', 8348.71);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (90, 'Advanced 5thgeneration system engine', 58, 2015, 'webtoon', 8786.73);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (91, 'La liberté d''avancer à l''état pur', 51, 2005, 'concept art', 7470.02);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (92, 'Future-proofed fresh-thinking adapter', 22, 2017, 'graphic novel', 3264.02);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (93, 'Vision-oriented demand-driven utilization', 41, 2022, 'concept art', 7312.37);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (94, 'Persevering multimedia focus group', 58, 2009, 'εικονογράφηση', 1466.73);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (95, 'Le plaisir de changer à la pointe', 27, 2021, 'animation', 8049.49);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (96, 'Le plaisir d''évoluer avant-tout', 23, 2024, 'webtoon', 3704.53);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (97, 'Le droit de changer sans soucis', 3, 2001, 'εικονογράφηση', 2726.37);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (98, 'L''assurance d''avancer sans soucis', 35, 2025, 'εικονογράφηση', 6446.72);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (99, 'La possibilité d''évoluer plus rapidement', 7, 1991, 'concept art', 1993.25);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (100, 'L''assurance d''atteindre vos buts de manière efficace', 55, 2026, 'concept art', 2795.06);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (101, 'La possibilité de changer naturellement', 3, 2015, 'animation', 4873.88);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (102, 'Switchable stable Graphical User Interface', 34, 2000, 'concept art', 989.05);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (103, 'Mandatory grid-enabled functionalities', 10, 2014, 'graphic novel', 4950.04);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (104, 'Robust mission-critical extranet', 20, 1992, 'webtoon', 5354.86);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (105, 'L''art d''innover de manière efficace', 51, 2003, 'εικονογράφηση', 8095.26);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (106, 'Le confort de rouler naturellement', 19, 2024, 'graphic novel', 3247.15);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (107, 'Multi-lateral eco-centric system engine', 25, 2006, 'webtoon', 5686.87);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (108, 'L''assurance de changer sans soucis', 55, 2025, 'webtoon', 4346.11);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (109, 'Business-focused incremental architecture', 28, 2014, 'concept art', 1579.42);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (110, 'Up-sized uniform project', 34, 1991, 'εικονογράφηση', 2866.32);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (111, 'Switchable multimedia software', 10, 2000, 'comics', 7990.37);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (112, 'Public-key zero administration framework', 33, 1990, 'graphic novel', 619.22);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (113, 'Polarized reciprocal array', 20, 2003, 'concept art', 1430.32);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (114, 'Profound multi-state policy', 40, 2005, 'εικονογράφηση', 1001.11);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (115, 'Inverse mobile functionalities', 21, 2021, 'comics', 7872.1);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (116, 'L''art d''évoluer plus rapidement', 47, 1994, 'animation', 2400.01);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (117, 'Realigned context-sensitive task-force', 20, 1997, 'graphic novel', 4295.71);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (118, 'Function-based multi-tasking model', 32, 1997, 'concept art', 4694.57);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (119, 'Networked responsive benchmark', 54, 2021, 'webtoon', 7346.76);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (120, 'Le pouvoir d''évoluer à la pointe', 59, 2015, 'graphic novel', 788.82);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (121, 'Extended encompassing time-frame', 50, 1999, 'animation', 7012.75);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (122, 'Universal mobile challenge', 17, 2004, 'εικονογράφηση', 2958.77);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (123, 'Realigned systematic Graphic Interface', 33, 2025, 'graphic novel', 2938.11);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (124, 'Multi-lateral solution-oriented infrastructure', 58, 2021, 'animation', 2857.46);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (125, 'Public-key reciprocal success', 13, 2019, 'εικονογράφηση', 7795.5);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (126, 'Le confort d''évoluer à sa source', 59, 2008, 'graphic novel', 3716.81);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (127, 'Digitized clear-thinking website', 52, 2026, 'εικονογράφηση', 1431.69);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (128, 'Switchable object-oriented approach', 48, 2026, 'webtoon', 6638.19);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (129, 'Synchronized 5thgeneration focus group', 28, 2011, 'graphic novel', 7529.03);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (130, 'Innovative context-sensitive challenge', 21, 2007, 'animation', 2409.43);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (131, 'La possibilité de louer plus facilement', 35, 2025, 'εικονογράφηση', 3019.36);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (132, 'Persevering composite contingency', 10, 2025, 'comics', 2447.79);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (133, 'Team-oriented actuating system engine', 37, 2015, 'webtoon', 3641.14);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (134, 'Enterprise-wide systemic collaboration', 2, 2013, 'concept art', 3716.46);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (135, 'La liberté de concrétiser vos projets à la pointe', 7, 2021, 'webtoon', 7633.84);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (136, 'Assimilated exuding definition', 54, 2026, 'concept art', 4674.38);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (137, 'Profound high-level moratorium', 28, 2014, 'webtoon', 3007.49);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (138, 'Cross-group maximized software', 60, 2021, 'webtoon', 1598.08);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (139, 'User-friendly incremental collaboration', 18, 2013, 'webtoon', 2306.96);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (140, 'Inverse client-server structure', 22, 2024, 'animation', 7669.41);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (141, 'Le droit de rouler de manière efficace', 31, 2016, 'comics', 385.59);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (142, 'L''art d''innover avant-tout', 15, 1997, 'webtoon', 7674.44);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (143, 'Versatile 4thgeneration complexity', 18, 2006, 'comics', 7028.94);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (144, 'Le plaisir d''atteindre vos buts à l''état pur', 51, 2020, 'concept art', 2528.34);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (145, 'Optional dedicated concept', 41, 2016, 'comics', 5024.1);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (146, 'Front-line directional protocol', 13, 2024, 'comics', 8844.15);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (147, 'Proactive didactic hub', 10, 2011, 'εικονογράφηση', 8490.65);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (148, 'Diverse national interface', 14, 2014, 'webtoon', 2819.56);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (149, 'Up-sized interactive knowledgebase', 37, 2014, 'webtoon', 4720.12);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (150, 'Multi-lateral tertiary database', 38, 2014, 'εικονογράφηση', 1017.1);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (151, 'Integrated responsive support', 18, 2026, 'animation', 448.09);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (152, 'Organic next generation portal', 36, 2022, 'εικονογράφηση', 8896.17);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (153, 'Le plaisir de changer à sa source', 59, 2012, 'webtoon', 5984.31);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (154, 'Exclusive bifurcated system engine', 22, 2022, 'graphic novel', 5479.13);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (155, 'Configurable heuristic structure', 17, 2021, 'graphic novel', 7558.7);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (156, 'La liberté d''innover en toute tranquilité', 3, 2021, 'εικονογράφηση', 244.88);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (157, 'User-centric high-level infrastructure', 52, 2025, 'graphic novel', 7536.83);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (158, 'Advanced mission-critical model', 30, 2012, 'graphic novel', 2499.03);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (159, 'Persevering encompassing help-desk', 54, 2022, 'graphic novel', 2003.73);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (160, 'Pre-emptive client-driven benchmark', 4, 2024, 'concept art', 6546.72);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (161, 'Digitized next generation definition', 42, 2025, 'webtoon', 4813.83);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (162, 'Le droit d''atteindre vos buts sans soucis', 55, 2023, 'animation', 5566.87);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (163, 'La liberté de louer de manière sûre', 55, 2025, 'concept art', 5382.68);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (164, 'Function-based systemic artificial intelligence', 32, 2010, 'webtoon', 3089.5);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (165, 'Persistent maximized hardware', 12, 1994, 'concept art', 7778.32);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (166, 'Quality-focused multi-tasking moderator', 12, 2006, 'concept art', 4708.85);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (167, 'Cross-platform even-keeled frame', 25, 2020, 'comics', 8333.27);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (168, 'Automated attitude-oriented parallelism', 14, 2009, 'animation', 2206.01);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (169, 'Balanced asymmetric moderator', 28, 2019, 'concept art', 1182.05);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (170, 'Organized non-volatile benchmark', 14, 2017, 'webtoon', 4422.82);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (171, 'Networked secondary website', 36, 2010, 'graphic novel', 8974.86);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (172, 'Re-engineered logistical pricing structure', 26, 2026, 'concept art', 6549.06);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (173, 'Polarized needs-based adapter', 13, 1999, 'concept art', 4984.21);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (174, 'Distributed foreground challenge', 10, 1999, 'εικονογράφηση', 7185.97);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (175, 'Assimilated bi-directional infrastructure', 52, 2023, 'webtoon', 7795.51);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (176, 'Cross-group composite monitoring', 18, 2021, 'graphic novel', 8471.71);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (177, 'Function-based 3rdgeneration analyzer', 12, 1998, 'graphic novel', 8669.76);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (178, 'User-friendly asynchronous system engine', 45, 2012, 'εικονογράφηση', 4142.78);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (179, 'Robust multi-state capability', 12, 1993, 'εικονογράφηση', 6135.34);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (180, 'Le confort d''innover naturellement', 27, 2025, 'concept art', 4433.19);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (181, 'L''art de concrétiser vos projets à sa source', 35, 2023, 'graphic novel', 2027.38);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (182, 'Fully-configurable impactful encoding', 24, 2019, 'comics', 4217.48);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (183, 'Profound foreground instruction set', 48, 2021, 'εικονογράφηση', 8106.18);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (184, 'Balanced mobile encryption', 10, 2022, 'comics', 4263.99);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (185, 'Right-sized contextually-based intranet', 4, 2019, 'animation', 5294.79);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (186, 'Ergonomic zero administration budgetary management', 46, 2009, 'graphic novel', 6822.98);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (187, 'L''avantage d''atteindre vos buts naturellement', 11, 2022, 'εικονογράφηση', 7828.34);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (188, 'Progressive 3rdgeneration methodology', 6, 2017, 'webtoon', 3926.53);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (189, 'Extended human-resource superstructure', 54, 2018, 'εικονογράφηση', 2060.64);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (190, 'Automated multi-tasking Local Area Network', 32, 2003, 'graphic novel', 1468.69);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (191, 'Devolved explicit encoding', 56, 2018, 'webtoon', 3837.44);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (192, 'L''art d''évoluer à la pointe #192', 55, 2023, 'webtoon', 1922.17);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (193, 'Decentralized non-volatile hub', 20, 2018, 'concept art', 5479.15);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (194, 'Extended optimizing archive', 6, 2003, 'comics', 1799.25);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (195, 'Reactive composite knowledgebase', 49, 2000, 'graphic novel', 6447.52);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (196, 'Open-architected bifurcated website', 40, 2000, 'comics', 1590.49);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (197, 'Customer-focused intangible initiative', 42, 2023, 'εικονογράφηση', 8100.35);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (198, 'Adaptive dynamic customer loyalty', 28, 2003, 'concept art', 8740.39);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (199, 'Business-focused empowering system engine', 42, 2021, 'graphic novel', 6665.24);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (200, 'Down-sized multi-tasking flexibility', 26, 1992, 'animation', 4713.11);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (201, 'Multi-layered attitude-oriented extranet', 57, 2007, 'graphic novel', 4419.13);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (202, 'Down-sized 5thgeneration data-warehouse', 9, 1996, 'εικονογράφηση', 5058.84);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (203, 'Le droit de rouler avant-tout', 23, 2022, 'animation', 5496.44);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (204, 'Team-oriented maximized migration', 38, 1998, 'webtoon', 6046.69);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (205, 'Self-enabling 5thgeneration core', 21, 2006, 'webtoon', 755.51);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (206, 'Streamlined solution-oriented matrices', 30, 2017, 'concept art', 7442.28);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (207, 'Business-focused explicit array', 34, 2023, 'comics', 7331.58);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (208, 'La liberté d''avancer en toute tranquilité', 19, 1992, 'comics', 5332.37);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (209, 'Expanded 24hour forecast', 5, 2026, 'animation', 5101.18);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (210, 'Secured secondary analyzer', 25, 2025, 'webtoon', 7211.7);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (211, 'Phased empowering archive', 30, 2025, 'animation', 4890.01);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (212, 'Total upward-trending moratorium', 10, 2010, 'εικονογράφηση', 287.92);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (213, 'Down-sized neutral productivity', 26, 1997, 'εικονογράφηση', 4836.17);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (214, 'Programmable optimal moratorium', 17, 1991, 'comics', 6752.93);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (215, 'Front-line modular application', 5, 2026, 'comics', 6605.33);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (216, 'Le pouvoir d''avancer naturellement', 55, 2023, 'webtoon', 1421.43);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (217, 'Le confort de changer plus facilement', 31, 2010, 'graphic novel', 6466.83);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (218, 'Realigned dedicated middleware', 30, 2013, 'animation', 2183.96);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (219, 'Versatile global initiative', 56, 2011, 'animation', 419.49);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (220, 'Grass-roots secondary projection', 16, 2026, 'εικονογράφηση', 3974.78);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (221, 'Down-sized maximized array', 50, 2001, 'concept art', 4312.98);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (222, 'Ameliorated grid-enabled archive', 25, 2015, 'concept art', 196.33);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (223, 'User-friendly web-enabled capacity', 14, 2021, 'webtoon', 354.67);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (224, 'Re-contextualized multi-state time-frame', 30, 2010, 'graphic novel', 2207.27);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (225, 'Fully-configurable methodical solution', 34, 2010, 'graphic novel', 6914.52);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (226, 'Distributed systemic website', 56, 1992, 'graphic novel', 5439.83);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (227, 'Inverse context-sensitive methodology', 34, 2000, 'concept art', 1143.39);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (228, 'Reactive bifurcated challenge', 24, 2008, 'concept art', 730.03);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (229, 'Le pouvoir d''avancer à sa source', 11, 2019, 'animation', 7279.37);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (230, 'Proactive responsive instruction set', 52, 2023, 'animation', 3638.21);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (231, 'Synchronized non-volatile Graphical User Interface', 1, 2020, 'εικονογράφηση', 507.46);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (232, 'Profound heuristic artificial intelligence', 49, 2023, 'εικονογράφηση', 4746.26);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (233, 'Le pouvoir de changer en toute tranquilité', 59, 2008, 'comics', 2335.38);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (234, 'Right-sized systematic orchestration', 60, 2015, 'εικονογράφηση', 6374.47);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (235, 'Synergized non-volatile conglomeration', 41, 2000, 'animation', 4969.81);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (236, 'La possibilité de rouler de manière efficace', 3, 2012, 'webtoon', 4229.44);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (237, 'Mandatory user-facing conglomeration', 33, 1992, 'εικονογράφηση', 5871.37);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (238, 'Le confort de concrétiser vos projets plus rapidement', 31, 1998, 'graphic novel', 865.25);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (239, 'Cloned clear-thinking ability', 42, 2018, 'graphic novel', 1881.17);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (240, 'Le confort d''atteindre vos buts en toute tranquilité', 19, 1992, 'animation', 8326.89);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (241, 'Ameliorated leadingedge portal', 5, 2015, 'concept art', 5739.44);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (242, 'Implemented coherent implementation', 38, 2014, 'εικονογράφηση', 4482.64);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (243, 'Sharable responsive ability', 4, 2026, 'graphic novel', 2093.24);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (244, 'Organic optimizing capability', 26, 2021, 'comics', 2218.47);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (245, 'Cross-platform discrete Graphic Interface', 1, 2023, 'animation', 5025.14);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (246, 'Organic asymmetric info-mediaries', 29, 2001, 'εικονογράφηση', 2170.13);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (247, 'Grass-roots leadingedge throughput', 36, 2002, 'concept art', 6819.09);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (248, 'Organic upward-trending framework', 26, 2009, 'webtoon', 5917.43);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (249, 'Function-based local support', 30, 2008, 'comics', 3131.76);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (250, 'Secured incremental leverage', 48, 2012, 'concept art', 7770.94);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (251, 'Implemented foreground concept', 50, 2009, 'animation', 7841.61);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (252, 'Customer-focused reciprocal neural-net', 10, 2010, 'εικονογράφηση', 4480.05);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (253, 'Assimilated demand-driven data-warehouse', 8, 1998, 'comics', 7338.93);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (254, 'Total explicit structure', 6, 2021, 'webtoon', 3796.73);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (255, 'Virtual impactful definition', 37, 2011, 'concept art', 8486.25);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (256, 'Team-oriented static Graphic Interface', 6, 1991, 'webtoon', 2307.99);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (257, 'Down-sized bandwidth-monitored emulation', 8, 2014, 'εικονογράφηση', 8493.21);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (258, 'Le confort de louer à l''état pur', 39, 2020, 'concept art', 6137.35);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (259, 'Public-key hybrid database', 37, 2006, 'graphic novel', 6731.36);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (260, 'Seamless neutral framework', 1, 2017, 'graphic novel', 8286.18);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (261, 'Quality-focused national implementation', 12, 2019, 'concept art', 918.92);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (262, 'La possibilité d''innover de manière efficace', 43, 2022, 'εικονογράφηση', 5485.36);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (263, 'User-centric regional customer loyalty', 33, 2020, 'comics', 654.29);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (264, 'Innovative composite Internet solution', 1, 2026, 'concept art', 2834.21);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (265, 'Le droit d''atteindre vos buts à l''état pur', 27, 2022, 'comics', 4026.57);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (266, 'La liberté de rouler sans soucis', 19, 1999, 'animation', 5720.04);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (267, 'Integrated user-facing alliance', 1, 2024, 'concept art', 1137.31);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (268, 'L''art d''atteindre vos buts à la pointe', 15, 2010, 'animation', 7296.9);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (269, 'La possibilité d''atteindre vos buts avant-tout', 55, 2024, 'graphic novel', 3977.07);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (270, 'User-friendly 4thgeneration benchmark', 29, 2009, 'graphic novel', 4041.23);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (271, 'Front-line didactic conglomeration', 40, 2016, 'animation', 2703.17);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (272, 'Pre-emptive regional infrastructure', 21, 2000, 'comics', 5531.08);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (273, 'Phased cohesive Internet solution', 2, 2005, 'animation', 8900.89);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (274, 'L''art de rouler à la pointe #274', 19, 2015, 'εικονογράφηση', 7815.29);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (275, 'Le plaisir de concrétiser vos projets sans soucis', 43, 2012, 'εικονογράφηση', 7210.84);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (276, 'La liberté d''avancer autrement', 15, 2014, 'εικονογράφηση', 5433.89);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (277, 'Front-line fresh-thinking function', 42, 2025, 'animation', 1908.61);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (278, 'Adaptive bandwidth-monitored architecture', 36, 2009, 'concept art', 4867.1);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (279, 'Virtual global protocol', 25, 2022, 'graphic novel', 3161.33);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (280, 'Distributed logistical product', 60, 2022, 'εικονογράφηση', 1621.86);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (281, 'Open-source bandwidth-monitored project', 20, 1992, 'webtoon', 5609.67);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (282, 'Customer-focused content-based website', 13, 2009, 'εικονογράφηση', 7637.15);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (283, 'L''art d''évoluer plus rapidement #283', 43, 2000, 'animation', 8881.28);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (284, 'Cross-group grid-enabled encoding', 41, 2024, 'webtoon', 579.61);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (285, 'Distributed leadingedge Local Area Network', 20, 1992, 'concept art', 4648.86);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (286, 'Cross-platform neutral utilization', 36, 2009, 'animation', 2071.17);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (287, 'Optimized web-enabled capacity', 45, 2024, 'concept art', 2605.84);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (288, 'Le droit de concrétiser vos projets de manière efficace', 43, 2024, 'graphic novel', 7493.53);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (289, 'Le droit de louer à sa source', 23, 2020, 'concept art', 2023.94);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (290, 'La liberté d''avancer en toute tranquilité #290', 27, 2024, 'animation', 3517.32);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (291, 'Universal needs-based moderator', 58, 2013, 'εικονογράφηση', 5054.96);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (292, 'Fully-configurable interactive benchmark', 25, 2011, 'webtoon', 7792.02);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (293, 'Monitored composite access', 2, 1998, 'graphic novel', 1976.98);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (294, 'Digitized real-time portal', 32, 2015, 'animation', 8977.63);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (295, 'L''assurance d''atteindre vos buts de manière sûre', 11, 2017, 'concept art', 1746.12);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (296, 'Customer-focused system-worthy definition', 2, 2026, 'comics', 8837.44);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (297, 'Multi-lateral web-enabled archive', 8, 2003, 'animation', 1151.96);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (298, 'La liberté d''avancer sans soucis', 39, 2010, 'webtoon', 4667.55);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (299, 'Visionary regional firmware', 57, 1996, 'animation', 2153.31);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (300, 'Intuitive interactive pricing structure', 20, 1990, 'comics', 8020.08);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (301, 'Reduced fault-tolerant emulation', 49, 2008, 'webtoon', 1398.59);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (302, 'User-centric real-time moderator', 41, 2019, 'comics', 5810.63);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (303, 'Enterprise-wide multi-tasking instruction set', 53, 2016, 'concept art', 7745.77);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (304, 'Function-based 5thgeneration open architecture', 22, 2016, 'comics', 825.03);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (305, 'Seamless eco-centric moderator', 16, 2019, 'animation', 4223.03);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (306, 'L''assurance d''atteindre vos buts à sa source', 55, 2021, 'concept art', 7171.17);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (307, 'Fundamental demand-driven strategy', 28, 2007, 'comics', 234.3);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (308, 'Visionary upward-trending parallelism', 30, 2019, 'comics', 4004.04);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (309, 'Organic cohesive help-desk', 4, 2025, 'animation', 3196.35);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (310, 'L''assurance d''innover plus rapidement', 7, 1993, 'animation', 1673.57);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (311, 'Robust dynamic ability', 41, 1997, 'graphic novel', 6430.22);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (312, 'Exclusive radical policy', 34, 2005, 'animation', 1025.33);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (313, 'L''art d''avancer à l''état pur', 11, 1990, 'εικονογράφηση', 5442.44);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (314, 'Le pouvoir d''atteindre vos buts sans soucis', 51, 2010, 'graphic novel', 6995.4);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (315, 'Persistent real-time implementation', 28, 2006, 'webtoon', 2076.55);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (316, 'Synergistic bi-directional hub', 60, 2016, 'animation', 7891.89);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (317, 'Optional web-enabled software', 6, 2026, 'concept art', 2414.7);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (318, 'Organized optimal Graphic Interface', 28, 2022, 'concept art', 2831.44);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (319, 'Re-contextualized homogeneous help-desk', 48, 2024, 'εικονογράφηση', 4771.74);
INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES (320, 'Advanced well-modulated help-desk', 17, 1992, 'concept art', 5505.9);
SELECT setval('artworks_artwork_id_seq', (SELECT MAX(artwork_id) FROM artworks));

-- ---- ΣΥΝΔΕΣΗ ΕΡΓΩΝ - ΟΜΑΔΩΝ (artwork_genres) ----
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (1, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (1, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (1, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (2, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (2, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (2, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (3, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (3, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (3, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (4, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (4, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (5, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (5, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (6, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (6, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (6, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (7, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (7, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (8, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (8, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (9, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (9, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (9, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (10, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (10, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (11, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (11, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (12, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (12, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (13, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (13, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (14, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (14, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (14, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (15, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (15, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (15, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (16, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (16, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (17, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (17, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (18, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (18, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (19, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (20, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (21, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (22, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (22, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (22, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (23, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (23, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (24, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (24, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (24, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (25, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (25, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (25, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (26, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (27, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (28, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (28, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (28, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (29, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (29, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (29, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (30, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (31, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (31, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (32, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (33, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (33, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (34, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (34, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (34, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (35, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (36, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (36, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (37, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (37, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (37, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (38, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (38, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (39, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (40, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (40, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (40, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (41, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (41, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (41, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (42, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (42, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (43, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (44, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (45, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (45, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (45, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (46, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (47, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (47, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (48, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (48, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (49, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (49, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (50, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (50, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (51, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (51, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (52, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (52, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (53, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (54, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (54, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (54, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (55, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (55, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (56, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (56, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (56, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (57, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (58, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (59, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (59, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (59, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (60, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (61, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (61, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (61, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (62, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (62, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (63, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (63, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (63, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (63, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (64, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (65, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (66, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (66, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (67, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (67, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (67, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (67, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (68, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (68, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (68, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (69, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (70, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (70, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (71, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (72, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (73, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (73, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (74, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (75, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (75, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (76, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (76, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (76, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (77, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (77, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (78, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (79, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (80, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (80, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (81, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (82, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (82, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (82, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (83, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (84, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (85, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (85, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (85, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (86, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (86, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (87, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (87, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (87, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (88, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (89, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (89, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (90, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (90, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (90, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (91, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (91, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (91, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (92, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (92, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (92, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (93, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (93, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (93, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (94, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (94, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (94, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (95, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (96, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (96, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (96, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (97, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (97, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (98, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (98, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (98, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (99, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (100, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (100, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (101, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (101, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (101, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (102, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (102, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (103, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (103, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (104, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (105, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (106, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (106, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (106, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (107, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (107, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (107, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (108, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (109, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (109, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (109, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (110, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (110, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (111, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (111, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (112, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (112, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (113, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (114, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (114, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (115, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (116, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (116, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (116, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (117, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (117, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (117, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (118, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (118, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (118, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (119, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (119, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (119, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (120, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (121, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (121, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (122, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (122, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (122, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (123, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (123, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (123, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (124, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (125, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (125, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (125, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (126, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (126, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (126, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (127, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (127, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (128, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (128, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (129, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (129, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (130, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (130, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (131, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (131, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (131, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (132, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (132, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (132, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (133, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (134, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (134, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (134, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (134, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (135, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (135, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (135, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (136, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (136, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (136, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (137, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (137, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (138, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (138, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (139, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (139, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (139, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (140, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (141, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (141, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (142, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (143, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (144, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (144, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (145, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (145, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (145, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (146, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (147, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (148, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (148, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (148, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (149, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (149, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (149, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (150, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (150, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (151, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (151, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (151, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (152, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (153, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (153, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (153, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (154, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (155, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (155, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (156, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (157, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (157, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (158, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (158, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (159, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (159, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (159, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (160, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (160, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (160, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (161, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (161, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (162, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (162, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (163, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (164, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (165, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (165, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (165, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (166, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (166, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (167, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (168, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (169, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (170, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (171, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (171, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (172, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (172, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (173, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (173, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (174, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (175, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (176, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (176, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (177, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (177, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (177, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (178, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (178, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (178, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (179, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (180, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (180, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (181, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (182, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (182, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (182, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (183, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (183, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (183, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (184, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (185, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (186, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (186, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (187, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (187, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (187, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (188, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (188, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (188, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (189, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (189, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (189, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (190, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (190, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (191, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (191, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (192, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (192, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (193, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (193, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (194, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (194, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (195, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (196, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (196, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (197, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (198, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (198, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (198, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (199, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (199, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (199, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (200, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (200, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (201, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (201, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (201, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (202, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (202, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (203, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (203, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (203, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (204, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (204, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (204, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (205, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (206, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (206, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (206, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (207, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (207, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (207, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (208, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (208, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (208, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (209, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (209, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (209, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (210, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (211, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (212, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (213, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (213, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (213, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (214, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (214, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (214, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (215, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (215, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (216, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (217, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (217, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (217, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (218, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (218, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (219, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (220, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (221, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (221, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (221, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (222, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (223, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (223, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (223, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (224, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (224, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (225, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (225, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (225, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (226, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (226, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (226, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (227, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (227, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (228, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (229, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (229, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (229, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (230, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (230, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (231, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (232, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (233, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (233, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (234, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (234, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (235, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (236, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (237, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (237, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (238, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (238, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (238, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (239, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (240, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (241, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (241, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (242, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (242, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (243, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (244, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (244, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (244, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (245, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (245, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (245, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (246, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (247, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (247, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (248, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (248, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (248, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (249, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (249, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (249, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (250, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (251, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (251, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (251, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (252, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (252, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (253, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (254, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (254, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (254, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (255, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (256, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (257, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (257, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (258, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (258, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (259, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (260, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (261, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (262, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (263, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (264, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (265, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (265, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (266, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (267, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (267, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (267, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (268, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (268, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (269, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (270, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (271, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (272, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (273, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (274, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (274, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (275, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (276, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (276, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (277, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (277, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (277, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (278, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (279, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (280, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (280, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (280, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (281, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (282, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (282, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (282, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (283, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (284, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (284, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (284, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (285, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (286, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (286, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (287, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (287, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (288, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (289, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (290, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (290, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (291, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (292, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (292, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (292, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (293, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (293, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (294, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (294, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (294, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (295, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (295, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (296, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (296, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (296, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (297, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (297, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (297, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (298, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (298, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (298, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (299, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (299, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (300, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (300, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (301, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (301, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (301, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (302, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (302, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (303, 4);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (304, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (305, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (305, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (306, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (306, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (306, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (307, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (307, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (308, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (309, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (309, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (309, 12);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (310, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (310, 10);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (311, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (311, 15);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (312, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (313, 1);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (314, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (314, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (315, 3);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (316, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (316, 11);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (317, 8);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (318, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (318, 9);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (319, 2);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (319, 6);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (319, 7);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (320, 5);
INSERT INTO artwork_genres (artwork_id, genre_id) VALUES (320, 12);

-- ---- ΠΕΛΑΤΕΣ (customers) -- αρχικοποιούνται με total_spent = 0 ----
-- Το συνολικό ποσό ενημερώνεται ΑΥΤΟΜΑΤΑ από το trigger όταν εισαχθούν οι αγορές (purchases)
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (1, 'Ιωάννης-Ευκλείδης Χρονόπουλος', 'Πετρανών 090-488,, 156 46 Καλαμάτα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (2, 'Tiffany Scott', '32059 Garcia Ridge, West Davidchester, IN 15777', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (3, '藤井 陽一', '愛媛県横浜市旭区芝大門3丁目5番15号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (4, 'Alexandrie Boulay-Pires', '88, rue Legros, 39253 Riou', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (5, 'Βιργινία Χαλκίδου', 'Πλατεία Πετράδων 720-412,, ΤΚ 347 89 Γρεβενά', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (6, 'Christopher Solis', '76156 Meredith Branch, Barbaraland, KY 72912', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (7, '田中 淳', '長野県調布市無栗屋35丁目3番8号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (8, 'Marine Dos Santos', '58, rue de Perrier, 32702 Étienne-sur-Mer', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (9, 'Γεράσιμος Λάλας', 'Ενωτιάδη 8,, 853 47 Ρέθυμνο', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (10, 'Sylvia Hernandez', '41461 Stewart Hills, Lake Renee, AR 09406', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (11, '前田 香織', '長崎県香取郡東庄町竜泉1丁目1番11号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (12, 'Alexandre Le Gauthier', '965, boulevard de Vasseur, 06466 Wagner-sur-Teixeira', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (13, 'Λεωνιδιά Παπασπηλιωτοπούλου', 'Καλογέρου 8,, ΤΚ 56810 Κόρινθος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (14, 'Michael Day', '761 Bernard Greens, East Robertoborough, KY 28469', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (15, '三浦 明美', '岩手県神津島村三筋31丁目12番6号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (16, 'Christelle Philippe', '56, avenue Frédérique Lesage, 25191 Malletboeuf', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (17, 'Δημούλα-Ολύμπια Τζιρατούδη', 'Κλειτσού 8,, 342 17 Ερμούπολη', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (18, 'Raymond Arias', '0441 Joshua Tunnel Suite 516, Garnerchester, CO 16185', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (19, '鈴木 あすか', '栃木県長生郡長生村東神田37丁目11番8号 クレスト上広谷429', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (20, 'Olivier-Guillaume Jacques', '54, rue Joseph Michaud, 12732 Antoine', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (21, 'Μηλιά Αθανασιάδη', 'Πλ. Αμφείας 2,, 070 09 Αργοστόλι', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (22, 'Anthony Goodwin', '30570 Barry Pine Suite 781, Burchfurt, PR 10674', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (23, '山本 翔太', '山形県印西市中宮祠12丁目1番8号 橋場アーバン040', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (24, 'Adrien de Ruiz', '27, avenue Eugène Marques, 44282 Moulin-sur-Bertrand', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (25, 'Βαλεντίνος Μαστρογιώργης', 'Γραμμένου 97,, ΤΚ 057 92 Πολύγυρος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (26, 'Carolyn Wheeler', '70271 Martinez Point, East Lisaville, PW 38773', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (27, '西村 真綾', '静岡県港区細野35丁目11番2号 箪笥町シティ516', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (28, 'Patricia Paul', '573, rue de Dos Santos, 34221 Pottier-les-Bains', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (29, 'Εφραίμ-Δωρόθεος Φωτόπουλος', 'Τυρού 90,, ΤΚ 20824 Γρεβενά', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (30, 'Alyssa Carter', '0950 Brown Rue, New Valerieshire, TN 73225', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (31, '佐藤 加奈', '茨城県葛飾区元浅草4丁目27番4号 天神島アーバン526', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (32, 'Mathilde-Renée Chauveau', '38, avenue Marine David, 82623 Gauthier', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (33, 'Χρυσοβαλάντου Φασατάκη', 'Βερίνου 85,, ΤΚ 070 02 Βόλος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (34, 'Jared Gill', '43274 Pitts Wall Suite 013, Davidton, NE 25887', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (35, '藤原 幹', '長崎県香取市小入18丁目8番8号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (36, 'Arnaude Delattre', '90, avenue de Morvan, 03890 Sainte Philippe-sur-Mer', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (37, 'Κυριάκος Βιλδός', 'Πάρ. Ηλιορράχης 0,, 15205 Τρίκαλα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (38, 'Dominic Mosley', '83419 Michelle Dale Apt. 861, West Lauren, VA 15421', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (39, '田中 修平', '広島県横浜市瀬谷区港南14丁目16番18号 シャルム蔵前040', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (40, 'Manon Picard', '354, rue Olivie Cohen, 55375 Saint Laetitiadan', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (41, 'Ευριπίδης Φαλιέρος', 'Αμοργιανών 7,, 393 60 Σάμος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (42, 'Alex Andrews', '96056 Dominguez Forks Apt. 879, South Amy, NJ 61400', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (43, '佐藤 康弘', '京都府夷隅郡御宿町平須賀19丁目13番20号 クレスト中鉢石町720', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (44, 'Patricia Gimenez', '16, chemin Amélie Gaudin, 75490 Chevalier', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (45, 'Θεοχάρης-Πλάτων Βαβουλίδης', 'Λεωφόρος Κορίτιανης 22-09,, ΤΚ 76953 Τρίπολη', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (46, 'Michelle Jimenez', '897 Caldwell Burgs, Port William, DC 22406', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (47, '石井 晃', '佐賀県横浜市都筑区箪笥町40丁目5番20号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (48, 'Josette Le Lemoine', '70, rue de Baron, 34322 Sainte Philippinedan', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (49, 'Λουκιανός Λώλος', 'Καμαρών 67,, ΤΚ 792 14 Αλεξανδρούπολη', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (50, 'Sandra Lewis', 'Unit 4479 Box 6725, DPO AE 08772', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (51, '小川 修平', '秋田県山武市筑土八幡町26丁目17番14号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (52, 'Constance-Danielle Turpin', '331, chemin de Bernier, 62192 Chartier', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (53, 'Φρίξος Γκικόπουλος', 'Καραγιοβάννη 742,, 65798 Ζάκυνθος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (54, 'John Powell', '0645 Wendy Cliffs, West Nicholasport, MT 04786', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (55, '三浦 里佳', '山梨県文京区中鉢石町2丁目15番9号 コート隼町481', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (56, 'Bertrand Guillaume', 'avenue Augustin Poirier, 97297 Saint Célina', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (57, 'Σπάρτη Γεωργακοπούλου', 'Πλ. Ασπρούλας 195,, 44615 Αργοστόλι', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (58, 'Teresa Bailey DDS', '02549 Melissa Ridge, Lake Meagan, OH 84547', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (59, '渡辺 学', '富山県横浜市緑区二つ室20丁目6番8号 蔵前アーバン697', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (60, 'Margaud-Brigitte Delattre', '84, chemin Michelle Grégoire, 02441 Da Costa-sur-Seguin', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (61, 'Αλίκη Νικολάτου', 'Μπεκάκου 25-28,, 56186 Τρίκαλα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (62, 'Allen Cooper', '5069 Moore Run Suite 981, Dianebury, CA 61610', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (63, '西村 翔太', '青森県立川市五味ヶ谷30丁目15番15号 シティ上高野918', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (64, 'Honoré Traore', 'avenue de Mercier, 29766 Lambert', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (65, 'Κερασιά-Παγώνα Χρυσικάκη', 'Βράχου 3,, ΤΚ 54618 Αγ. Νικόλαος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (66, 'Tammy Bell', '2466 Jones Way, North Jacob, MP 35675', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (67, '高橋 花子', '青森県横浜市中区氏家24丁目21番15号 シャルム三ノ輪768', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (68, 'Virginie Le Masse', '8, avenue de Gimenez, 82453 Marin', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (69, 'Λαυρέντιος Μεταξάς', 'Λιβαρτζίου 67,, 887 85 Ζάκυνθος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (70, 'Steven Green', '77483 Schultz Canyon Apt. 201, South Georgeberg, RI 07662', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (71, '藤田 智也', '岩手県港区三筋3丁目16番16号 入谷コート457', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (72, 'Aurore-Alix Masson', '429, boulevard de Aubert, 18556 Sainte Rogerboeuf', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (73, 'Αχιλλεία Λιάκου', 'Πλ. Μαυρίλου 78,, ΤΚ 366 74 Λευκάδα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (74, 'William Gonzalez', '5287 Wilson Extensions, Nelsontown, LA 29704', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (75, '木村 翼', '千葉県府中市氏家20丁目27番7号 箭坪クレスト359', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (76, 'Pierre Ledoux', '5, boulevard de Le Roux, 60389 Legrand', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (77, 'Υβόννη Μηλιάδου', 'Σινεβρού 25,, 04265 Αθήνα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (78, 'Michael Kramer', '9583 Roach Summit, East Thomasland, AR 93814', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (79, '高橋 真綾', '愛媛県中央区津久戸町2丁目11番12号 前弥六南町コート000', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (80, 'Antoinette Langlois', '85, rue Leclerc, 34634 Barbe-sur-Mer', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (81, 'Γαβριήλ Δανέζης', 'Αλεπούς 33,, ΤΚ 43059 Τρίκαλα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (82, 'Melissa Wilson', '5535 Hansen Garden, Justinview, ME 87175', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (83, '鈴木 裕美子', '沖縄県横浜市旭区勝どき40丁目21番7号 卯の里コート703', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (84, 'Bernadette Lefort', '173, rue de Pons, 46246 GrosVille', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (85, 'Νικήτας Παπαπανός', 'Γαβρολίμνης 76,, 253 98 Τρίκαλα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (86, 'Grant Nguyen', '730 Ashley Plain, Alimouth, NH 30155', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (87, '吉田 洋介', '岐阜県印旛郡印旛村台東19丁目8番14号 手岡クレスト104', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (88, 'Patrick Barbier', 'rue Jean Daniel, 14428 Sanchez', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (89, 'Τηλεμαχος-Ιουλιανός Νταβάς', 'Δωματίων 05-81,, ΤΚ 85893 Μυτιλήνη', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (90, 'Christopher Carlson', '0913 Shane Parks Apt. 601, Larsonfort, MS 40397', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (91, '西村 陽子', '岡山県長生郡睦沢町鳥越28丁目17番19号 百村シャルム603', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (92, 'Christophe Aubert du Bouvier', '30, boulevard Paul Navarro, 42373 LopesBourg', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (93, 'Ησαΐας Ορφανιώτης', 'Ιωνίας 436-630,, 46181 Βέροια', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (94, 'Sabrina Young', '54049 Nathan Falls, South Elizabethfort, AK 61718', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (95, '渡辺 知実', '山形県足立区天神島27丁目25番16号 パーク前弥六725', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (96, 'Margot Pages', '8, avenue Gilbert Petitjean, 53956 Saint Émile', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (97, 'Αμβρόσιος Συρρής', 'Ιθώμης 973-676,, ΤΚ 697 16 Πολύγυρος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (98, 'Pamela Jones', '840 Lisa Trail, Knightmouth, LA 80572', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (99, '斉藤 くみ子', '愛知県神津島村手岡3丁目9番15号 睦コート807', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (100, 'Corinne Bouchet-Texier', '5, boulevard Merle, 63986 Léger', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (101, 'Βελισσάριος Κωστίδης', 'Παπακώστα 763,, ΤΚ 65351 Σπάρτη', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (102, 'Amber Ruiz', '1375 Johnny Track Suite 916, Lake Dennis, MS 92363', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (103, '山本 健一', '熊本県練馬区独鈷沢29丁目18番17号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (104, 'Lucy Maillot', '58, chemin de Rodriguez, 18268 Laurent', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (105, 'Ερασμία Κοντού', 'Πατελλή 04-34,, 81721 Κοζάνη', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (106, 'Cheryl Hanson', '621 Jose Creek, East Ruthburgh, LA 63216', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (107, '小林 あすか', '愛知県富津市柿木沢40丁目16番15号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (108, 'Stéphanie Le Gall', '1, rue de Richard, 64202 Saint Luc', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (109, 'Αγγελής Σιδηρόπουλος', 'Ξεχασμένης 7,, ΤΚ 123 76 Δράμα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (110, 'Theresa Mckinney', '45331 Wilson Plaza, West Kimberlyport, VI 26488', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (111, '吉田 陽一', '岩手県白井市氏家新田6丁目6番2号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (112, 'Nathalie Gilbert', '6, boulevard Luce Leleu, 29822 Lévy', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (113, 'Ιερεμίας Αμπατζιάνης', 'Λεωφ. Περιβλέπτου 7,, ΤΚ 126 52 Ιωάννινα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (114, 'Christina Pearson', '620 Gary Junction Apt. 271, Archerborough, IL 76395', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (115, '松本 和也', '宮城県印旛郡本埜村藤金40丁目6番10号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (116, 'Édouard Rivière Le Hoarau', '87, rue Garcia, 70938 Auger', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (117, 'Ηώ Πετσιά', 'Μενγκ 09,, 52111 Χαλκίδα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (118, 'Jordan Steele', '0156 White Well Suite 112, Port Jessicafurt, OH 35304', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (119, '中村 結衣', '宮崎県横浜市緑区平須賀41丁目3番20号 パーク千束834', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (120, 'Thierry Regnier', '543, rue de Lefort, 14705 Sainte André', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (121, 'Ευτύχιος Νικολαΐδης', 'Λεωφ. Ακριτοχωρίου 9,, 805 35 Φλώρινα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (122, 'Keith Monroe', '00346 Moore Flats Suite 076, Coryberg, ME 76531', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (123, '村上 明美', '新潟県長生郡一宮町芝公園22丁目13番5号 日光パレス108', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (124, 'Margot Jean', '1, rue de Barre, 88320 TexierBourg', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (125, 'Αριστείδης Μπερμπατιώτης', 'Πλατεία Ευζώνων 45,, ΤΚ 94904 Κατερίνη', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (126, 'Miguel Delgado', '90026 Gross Camp, New Rodneymouth, SC 27554', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (127, '佐藤 真綾', '茨城県山武郡芝山町押上18丁目20番13号 明石町シティ995', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (128, 'Michel Moreno', '33, rue Didier, 59231 Vallée', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (129, 'Κλέαρχος Τζιόρτζιος', 'Πάροδος Κοντολιανίκων 345,, 93529 Λάρισα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (130, 'Amanda Mcdonald MD', '51438 Matthew Lodge Suite 103, Tiffanyton, NJ 44412', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (131, '高橋 涼平', '長崎県鎌ケ谷市三筋22丁目14番20号 パレス戸島345', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (132, 'Martin Fernandes du Charrier', '22, rue Besson, 14538 Sainte Célinenec', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (133, 'Θέμις-Έλλη Μιχελακάκη', 'Βασιλικιάδων 033-699,, ΤΚ 538 64 Ξάνθη', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (134, 'John Coleman', '2755 Williams Spur, Port Melody, OR 54997', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (135, '西村 健一', '島根県横浜市緑区四区町39丁目13番3号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (136, 'Bernard Guillet-Regnier', '11, rue Pierre Loiseau, 16659 Royerdan', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (137, 'Θηρεσία Μιχελακάκη', 'Μιλέα 95,, ΤΚ 89322 Κιλκίς', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (138, 'Cindy Williams', '9027 Vincent Ways, North Regina, GA 12278', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (139, '斉藤 舞', '新潟県夷隅郡大多喜町下吉羽40丁目24番19号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (140, 'Margaud-Monique Maillot', '12, chemin Roger Dias, 75431 Delattre-la-Forêt', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (141, 'Βασιλική Ελευθερίου', 'Πλατεία Θραψανού 8,, ΤΚ 66495 Χαλκίδα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (142, 'Jesus Richmond', '49368 Young Summit Suite 800, Collinsmouth, IA 84825', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (143, '木村 七夏', '愛知県大網白里市芝大門34丁目4番17号 コート細竹064', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (144, 'Thibault Martel', 'rue Millet, 88251 Colas', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (145, 'Αθηνόδωρος Μωραΐτης', 'Εβροπούλων 09,, 41080 Καλαμάτα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (146, 'John Campbell', '71964 Chavez Trafficway Apt. 184, Johnville, KY 42657', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (147, '福田 京助', '長野県千代田区方京41丁目6番3号 松浦町シャルム055', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (148, 'Jacques-René Delorme', 'rue Maggie Fournier, 34530 CoulonVille', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (149, 'Αυγέρης Γκότσης', 'Σκορτσινού 948-640,, 67186 Ξάνθη', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (150, 'Brandon Coleman', '690 Bradley Mountain Suite 899, New Tracymouth, CO 05829', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (151, '石川 淳', '岐阜県福生市高輪22丁目18番10号 白金ハイツ734', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (152, 'Catherine de la Blanchard', '93, rue Bonneau, 51346 Pineau', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (153, 'Τριαντάφυλλος-Συμεών Περδίκης', 'Αρκίτσας 48,, ΤΚ 124 15 Χίος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (154, 'Mrs. Rhonda Rivers', '27069 Joseph Crescent, East Joannaburgh, NM 11391', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (155, '佐々木 零', '新潟県横浜市港北区小入40丁目27番17号 白金コート703', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (156, 'Julie Dumont', 'avenue Thomas Germain, 35120 Fernandezboeuf', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (157, 'Νικηφόρος Καλιάμπος', 'Γκούρας 31,, ΤΚ 090 57 Ιωάννινα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (158, 'Karina Garcia', '314 Smith Ville Apt. 423, West Andrewmouth, ME 09126', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (159, '森 千代', '福岡県印旛郡本埜村元浅草19丁目14番7号 方京コーポ277', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (160, 'Dorothée-Pauline Roger', 'rue Marin, 60811 Fleury', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (161, 'Κλεάνθης-Αριστοφάνης Δούνης', 'Σταμνάς 817,, 62184 Αργοστόλι', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (162, 'Tina Stafford', '8608 Deborah Villages Apt. 223, Lake Joseph, FM 55570', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (163, '中川 花子', '新潟県神津島村松石20丁目5番11号 西関宿ハイツ014', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (164, 'David Mary', '51, chemin Sabine Delaunay, 43297 Fischer', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (165, 'Βασιλική Κατσαφάδου', 'Σκιαδά 8,, 01228 Γρεβενά', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (166, 'Sean Mitchell', '304 Gallagher Islands Apt. 390, West Ashley, WV 71726', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (167, '中村 直子', '愛媛県富津市吾妻橋20丁目12番9号 長間アーバン990', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (168, 'Marcelle de Gay', '4, rue Hebert, 54482 Chevallier', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (169, 'Κύρος Αρμένης', 'Πλατεία Κρητηνίας 419,, 60654 Βόλος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (170, 'Bradley Simpson', '1759 David Throughway, Brianchester, AK 22603', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (171, '斉藤 修平', '秋田県南房総市細野23丁目9番20号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (172, 'Isaac Pages du Perrin', '47, rue Courtois, 50726 Martins', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (173, 'Σαράντης Τσακμάκης', 'Ομαλών 3,, ΤΚ 050 06 Γρεβενά', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (174, 'April Davis', '1232 Bradford Cliffs, Bairdbury, SD 20477', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (175, '山崎 千代', '鹿児島県川崎市中原区高輪36丁目27番15号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (176, 'Marcelle Allard', '41, rue Alphonse Didier, 56772 Charles-sur-Denis', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (177, 'Ιακωβίνα Μπατζάνη', 'Τούμπας 4,, ΤΚ 667 76 Χαλκίδα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (178, 'Tony Baker', '39351 Hall Landing, Justinview, KY 26182', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (179, '岡本 浩', '沖縄県山武郡横芝光町轟16丁目2番9号 麹町ハイツ357', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (180, 'Aimé Georges', 'rue Chevallier, 21600 Saint Philippine', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (181, 'Χριστόφορος Κουλίδης', 'Παπανδρέου 94-15,, 36354 Πολύγυρος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (182, 'Edward Boyd', 'PSC 2154, Box 7712, APO AP 65504', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (183, '加藤 くみ子', '茨城県君津市氏家9丁目25番20号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (184, 'Marianne Le Fernandez', '428, chemin Masse, 32983 Ferrand-sur-Mer', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (185, 'Χαρίκλεια Μασίκα', 'Πεταλιδίου 2,, 83243 Κόρινθος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (186, 'Justin Harrington', '8424 Martin Path Apt. 819, Lake Rayfort, TN 65063', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (187, '鈴木 京助', '鹿児島県羽村市皇居外苑10丁目12番13号 クレスト外国府間545', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (188, 'Patricia Gonzalez', '83, chemin Sylvie Raymond, 18535 Saint Juliette', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (189, 'Βησσαρίων Κυρίτσης', 'Λεωφ. Καριταίνης 8,, 86464 Χανιά', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (190, 'Sydney Tran', 'USNS Carpenter, FPO AP 90540', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (191, '伊藤 千代', '東京都荒川区箪笥町11丁目27番1号 コーポ湯本塩原002', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (192, 'Valérie Pascal de Lebrun', '550, rue Garcia, 97234 Barthelemyboeuf', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (193, 'Χρυσούλα Ροδίτου', 'Αρχαίας Ολυμπίας 017,, 584 68 Τρίκαλα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (194, 'Herbert Beard', '618 Thomas Curve, Anthonyside, MT 31560', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (195, '伊藤 聡太郎', '山口県長生郡長柄町日比谷公園14丁目18番3号 パレス京橋341', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (196, 'Amélie Hoarau', '52, rue de Joly, 62739 LecoqVille', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (197, 'Αλέξανδρος Πολυζωάκης', 'Καστανέας 75,, 78970 Γρεβενά', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (198, 'Mary Hernandez', '48340 Stone Field, Sarahberg, ME 12918', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (199, '藤田 舞', '千葉県板橋区日本堤12丁目12番12号 クレスト中小来川373', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (200, 'Julie Lefebvre', '50, chemin de Lefèvre, 90752 GuyotBourg', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (201, 'Δαμιανός Ρίγκος', 'Λεωφ. Αγριλοβούνου 0,, 714 17 Κομοτηνή', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (202, 'Michael Bradley', '4942 Howard Shore, Gilbertview, DE 55103', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (203, '中島 篤司', '山口県長生郡長生村戸塚町20丁目18番18号 コーポ吾妻橋729', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (204, 'Marie-Lucie Costa', '55, rue Bertin, 42764 Sainte Aiméedan', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (205, 'Αμβρόσιος-Ηρόδοτος Φανουργάκης', 'Σταγίρων 515-197,, 72778 Καστοριά', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (206, 'Samantha Boyle', '695 Elaine Plains, West Anthony, ME 62307', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (207, '西村 直人', '富山県羽村市鍛冶ケ沢24丁目12番8号 猿楽町アーバン255', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (208, 'Amélie Schmitt de la Dumont', '89, chemin Anne Lemaître, 91476 Albert', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (209, 'Γαβριέλλα Καλαϊτζοπούλου', 'Δένδρων Φαρσάλων 87,, ΤΚ 70125 Χανιά', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (210, 'Christopher Silva', '1776 Mitchell Square, Riveratown, AR 11424', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (211, '田中 幹', '高知県神津島村前弥六8丁目19番3号 東三島コーポ993', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (212, 'Thomas Leblanc', 'rue Fournier, 47961 Nicolasdan', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (213, 'Καλυψώ Μπρούζου', 'Πλ. Παγουριών 23-34,, 51272 Έδεσσα', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (214, 'Stephen Wright', '87407 Smith Plaza Suite 282, Meghanberg, IL 77419', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (215, '田中 香織', '秋田県福生市白金台2丁目3番7号', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (216, 'Aimé-Guy Hamon', '96, chemin de Royer, 94609 Sainte Christine', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (217, 'Μαλαματένια Ασλανίδου', 'Κορωνείας 80,, 349 97 Κόρινθος', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (218, 'Beverly Ward', '1750 Hinton Mills, North Paul, FL 38634', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (219, '中島 零', '京都府葛飾区花島22丁目7番16号 パレス津久戸町282', 0, FALSE);
INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES (220, 'Honoré Vallée', '8, avenue Martine Richard, 27691 Delmas-sur-Marin', 0, FALSE);
SELECT setval('customers_customer_id_seq', (SELECT MAX(customer_id) FROM customers));

-- ---- ΠΡΟΤΙΜΗΣΕΙΣ ΠΕΛΑΤΩΝ ΓΙΑ ΚΑΛΛΙΤΕΧΝΕΣ (customer_artist_preferences) ----
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (1, 12);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (1, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (3, 10);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (3, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (3, 25);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (3, 47);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (3, 52);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (4, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (4, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (4, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (5, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (5, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (6, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (6, 45);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (6, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (9, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (10, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (10, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (11, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (11, 12);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (11, 23);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (11, 35);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (11, 56);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (12, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (13, 47);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (14, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (14, 38);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (14, 57);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (16, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (17, 57);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (18, 2);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (18, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (19, 10);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (19, 12);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (19, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (19, 40);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (19, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (20, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (20, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (20, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (21, 7);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (21, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (21, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (21, 32);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (22, 28);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (23, 17);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (23, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (23, 28);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (23, 47);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (23, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (26, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (26, 40);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (27, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (27, 28);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (27, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (27, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (29, 8);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (29, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (29, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (29, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (31, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (32, 44);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (32, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (33, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (33, 46);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (33, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (33, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (34, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (34, 42);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (34, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (34, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (36, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (36, 46);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (36, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (36, 59);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (37, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (37, 7);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (37, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (38, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (38, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (39, 4);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (39, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (39, 9);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (39, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (39, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (40, 37);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (40, 55);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (41, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (41, 40);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (41, 42);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (41, 52);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (41, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (42, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (42, 40);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (42, 42);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (42, 53);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (43, 38);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (43, 39);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (44, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (45, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (45, 15);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (45, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (46, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (46, 37);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (46, 55);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (47, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (48, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (49, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (49, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (49, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (49, 38);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (50, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (50, 34);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (51, 9);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (51, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (51, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (51, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (51, 52);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (52, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (52, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (53, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (53, 17);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (53, 46);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (54, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (54, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (54, 23);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (54, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (54, 26);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (55, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (55, 38);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (55, 45);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (56, 25);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (56, 35);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (56, 40);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (56, 42);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (56, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (57, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (57, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (57, 16);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (57, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (57, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (58, 45);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (59, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (59, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (59, 30);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (60, 26);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (60, 34);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (60, 37);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (60, 42);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (61, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (61, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (61, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (61, 51);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (62, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (62, 53);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (62, 59);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (63, 3);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (63, 17);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (63, 28);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (63, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (63, 59);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (64, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (65, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (65, 53);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (66, 4);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (66, 8);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (66, 26);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (66, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (66, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (67, 8);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (67, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (67, 35);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (68, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (68, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (68, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (68, 25);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (68, 26);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (70, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (70, 36);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (71, 36);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (71, 53);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (72, 44);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (73, 40);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (73, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (73, 52);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (74, 32);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (74, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (74, 34);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (75, 8);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (75, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (75, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (76, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (76, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (76, 23);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (76, 27);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (76, 32);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (77, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (77, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (78, 44);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (78, 45);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (78, 46);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (78, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (78, 59);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (79, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (79, 32);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (79, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (79, 47);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (80, 12);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (80, 17);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (80, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (81, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (81, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (81, 32);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (82, 3);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (82, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (82, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (84, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (84, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (84, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (84, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (86, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (88, 30);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (88, 32);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (88, 53);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (89, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (89, 38);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (91, 37);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (91, 38);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (91, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (92, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (92, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (92, 34);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (92, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (96, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (96, 37);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (97, 26);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (98, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (98, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (98, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (98, 30);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (98, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (100, 9);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (100, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (101, 12);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (104, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (104, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (104, 57);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (104, 60);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (105, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (106, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (106, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (107, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (107, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (107, 51);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (107, 57);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (108, 7);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (108, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (108, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (108, 45);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (109, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (109, 51);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (110, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (110, 42);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (110, 55);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (111, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (112, 10);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (112, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (112, 26);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (112, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (112, 46);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (114, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (115, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (115, 60);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (117, 10);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (117, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (117, 35);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (117, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (117, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (118, 2);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (118, 28);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (119, 2);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (119, 4);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (119, 15);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (119, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (119, 55);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (120, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (120, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (120, 53);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (121, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (121, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (122, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (123, 4);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (123, 15);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (123, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (123, 60);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (124, 17);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (124, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (124, 46);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (125, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (125, 15);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (125, 16);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (125, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (126, 52);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (126, 55);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (127, 8);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (127, 40);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (127, 59);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (128, 15);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (128, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (128, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (129, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (129, 36);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (130, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (130, 32);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (131, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (131, 39);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (132, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (132, 39);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (132, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (132, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (133, 3);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (133, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (133, 30);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (133, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (134, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (134, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (134, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (135, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (136, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (136, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (136, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (137, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (138, 47);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (138, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (139, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (139, 36);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (139, 42);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (139, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (139, 52);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (140, 16);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (140, 38);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (141, 16);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (141, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (141, 45);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (142, 2);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (142, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (142, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (143, 4);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (143, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (143, 25);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (143, 35);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (144, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (144, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (144, 53);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (145, 15);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (145, 27);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (147, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (149, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (150, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (151, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (152, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (152, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (152, 42);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (153, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (153, 52);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (155, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (155, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (155, 34);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (155, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (155, 60);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (156, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (156, 15);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (156, 34);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (156, 50);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (158, 2);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (158, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (158, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (158, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (160, 2);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (160, 32);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (161, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (162, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (162, 60);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (163, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (163, 38);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (163, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (164, 30);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (164, 46);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (164, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (165, 9);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (165, 57);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (166, 37);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (166, 46);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (167, 28);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (168, 7);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (168, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (168, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (168, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (168, 30);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (169, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (170, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (170, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (171, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (171, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (171, 25);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (171, 44);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (171, 53);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (173, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (174, 12);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (174, 35);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (174, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (175, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (175, 20);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (176, 12);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (176, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (177, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (177, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (177, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (178, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (178, 46);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (178, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (179, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (179, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (179, 42);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (179, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (179, 53);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (180, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (180, 23);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (180, 52);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (181, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (181, 24);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (181, 44);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (182, 8);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (182, 21);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (182, 28);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (182, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (182, 44);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (183, 47);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (185, 4);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (186, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (187, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (187, 27);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (187, 29);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (188, 5);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (188, 25);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (188, 38);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (189, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (189, 35);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (189, 37);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (190, 18);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (190, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (190, 44);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (190, 60);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (191, 14);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (191, 39);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (191, 52);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (191, 54);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (192, 25);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (192, 40);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (193, 23);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (193, 48);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (196, 23);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (196, 39);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (196, 51);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (197, 39);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (198, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (198, 10);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (199, 3);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (199, 16);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (199, 28);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (199, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (200, 8);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (200, 45);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (202, 3);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (202, 16);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (202, 17);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (202, 22);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (202, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (203, 7);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (203, 11);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (203, 26);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (203, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (204, 8);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (204, 12);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (204, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (204, 37);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (204, 43);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (205, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (205, 36);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (205, 57);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (206, 37);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (206, 44);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (207, 1);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (208, 9);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (209, 2);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (209, 60);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (210, 6);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (210, 59);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (211, 19);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (213, 13);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (213, 35);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (213, 58);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (215, 7);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (215, 49);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (215, 57);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (215, 60);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (216, 8);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (216, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (217, 59);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (218, 31);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (218, 33);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (220, 32);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (220, 40);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (220, 41);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (220, 47);
INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES (220, 53);

-- ---- ΠΡΟΤΙΜΗΣΕΙΣ ΠΕΛΑΤΩΝ ΓΙΑ ΟΜΑΔΕΣ ΤΕΧΝΗΣ (customer_genre_preferences) ----
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (1, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (1, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (1, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (2, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (2, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (3, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (3, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (4, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (4, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (4, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (5, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (6, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (6, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (6, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (7, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (8, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (8, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (9, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (9, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (10, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (10, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (10, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (10, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (11, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (11, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (11, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (11, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (13, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (13, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (13, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (14, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (15, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (17, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (17, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (17, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (17, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (18, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (20, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (20, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (20, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (21, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (21, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (21, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (24, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (24, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (24, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (24, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (26, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (26, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (27, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (27, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (27, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (27, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (28, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (28, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (28, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (29, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (29, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (29, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (29, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (30, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (30, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (31, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (31, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (33, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (33, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (33, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (34, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (34, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (34, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (34, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (36, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (36, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (37, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (37, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (38, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (39, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (43, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (43, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (44, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (44, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (45, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (45, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (45, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (47, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (47, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (47, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (48, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (48, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (48, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (49, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (49, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (49, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (49, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (50, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (50, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (51, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (52, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (52, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (52, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (54, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (54, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (54, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (55, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (57, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (57, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (57, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (59, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (59, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (59, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (61, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (61, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (62, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (63, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (63, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (63, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (63, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (65, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (65, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (65, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (65, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (66, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (66, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (66, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (67, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (67, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (67, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (68, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (69, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (70, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (72, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (72, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (73, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (73, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (73, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (74, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (74, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (74, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (74, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (75, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (75, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (75, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (76, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (76, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (76, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (77, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (77, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (77, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (77, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (78, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (78, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (78, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (79, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (80, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (80, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (81, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (81, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (82, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (84, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (85, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (86, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (86, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (87, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (87, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (88, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (88, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (88, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (88, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (91, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (92, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (93, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (93, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (93, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (94, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (94, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (96, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (96, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (96, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (97, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (97, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (97, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (98, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (99, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (100, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (100, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (100, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (100, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (101, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (101, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (101, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (102, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (102, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (103, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (103, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (103, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (103, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (104, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (106, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (107, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (108, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (108, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (108, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (108, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (109, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (109, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (110, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (110, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (110, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (111, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (112, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (112, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (113, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (113, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (113, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (114, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (114, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (115, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (115, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (115, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (115, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (117, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (117, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (117, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (118, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (118, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (120, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (120, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (120, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (121, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (122, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (122, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (123, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (124, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (124, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (124, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (124, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (125, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (125, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (126, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (126, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (126, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (126, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (127, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (128, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (128, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (128, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (128, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (129, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (130, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (130, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (131, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (131, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (131, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (131, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (132, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (133, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (134, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (134, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (134, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (134, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (135, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (135, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (136, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (136, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (136, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (139, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (139, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (139, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (140, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (140, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (140, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (140, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (141, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (141, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (141, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (143, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (143, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (143, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (144, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (145, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (145, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (145, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (145, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (147, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (147, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (148, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (148, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (148, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (149, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (149, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (150, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (150, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (152, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (152, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (152, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (153, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (154, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (154, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (155, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (155, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (156, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (157, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (157, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (158, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (158, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (158, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (158, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (159, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (159, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (159, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (159, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (160, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (160, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (160, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (161, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (161, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (161, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (161, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (162, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (162, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (162, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (162, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (164, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (164, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (164, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (165, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (166, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (166, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (166, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (167, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (167, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (167, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (167, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (168, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (168, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (168, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (169, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (170, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (171, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (171, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (172, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (172, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (172, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (172, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (175, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (175, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (178, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (178, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (179, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (179, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (179, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (180, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (181, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (181, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (182, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (182, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (183, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (183, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (183, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (184, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (184, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (184, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (184, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (185, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (186, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (186, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (186, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (187, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (187, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (187, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (188, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (188, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (188, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (191, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (191, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (191, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (192, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (193, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (193, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (193, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (193, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (194, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (194, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (194, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (194, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (195, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (195, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (195, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (196, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (196, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (197, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (197, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (197, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (198, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (198, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (199, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (199, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (199, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (199, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (200, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (200, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (200, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (200, 15);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (201, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (201, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (201, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (201, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (202, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (202, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (202, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (202, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (203, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (204, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (204, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (204, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (205, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (205, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (205, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (206, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (207, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (207, 12);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (208, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (209, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (209, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (210, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (210, 5);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (210, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (210, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (211, 9);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (212, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (212, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (212, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (213, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (213, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (213, 10);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (213, 13);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (214, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (214, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (214, 7);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (214, 11);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (215, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (215, 2);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (215, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (217, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (217, 14);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (218, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (218, 4);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (218, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (219, 1);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (219, 3);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (220, 6);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (220, 8);
INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES (220, 15);

-- ---- ΑΓΟΡΕΣ (purchases) ----
-- Κάθε εγγραφή ενεργοποιεί το trigger trg_purchase_update (Ερώτημα 3.1):
--   ενημερώνει το customers.total_spent και -ενδεχομένως- αναθέτει τίτλο 'Χορηγός'

INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (1, 128, 20, 6638.19, TIMESTAMP '2025-09-01' + (1 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (2, 316, 8, 7891.89, TIMESTAMP '2025-09-01' + (2 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (3, 284, 8, 579.61, TIMESTAMP '2025-09-01' + (3 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (4, 47, 20, 7354.56, TIMESTAMP '2025-09-01' + (4 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (5, 163, 157, 5382.68, TIMESTAMP '2025-09-01' + (5 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (6, 18, 97, 7154.25, TIMESTAMP '2025-09-01' + (6 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (7, 216, 20, 1421.43, TIMESTAMP '2025-09-01' + (7 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (8, 104, 141, 5354.86, TIMESTAMP '2025-09-01' + (8 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (9, 256, 2, 2307.99, TIMESTAMP '2025-09-01' + (9 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (10, 25, 24, 7061.77, TIMESTAMP '2025-09-01' + (10 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (11, 112, 79, 619.22, TIMESTAMP '2025-09-01' + (11 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (12, 72, 162, 6272.94, TIMESTAMP '2025-09-01' + (12 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (13, 139, 162, 2306.96, TIMESTAMP '2025-09-01' + (13 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (14, 91, 157, 7470.02, TIMESTAMP '2025-09-01' + (14 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (15, 53, 97, 6773.65, TIMESTAMP '2025-09-01' + (15 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (16, 247, 184, 6819.09, TIMESTAMP '2025-09-01' + (16 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (17, 150, 157, 1017.1, TIMESTAMP '2025-09-01' + (17 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (18, 281, 7, 5609.67, TIMESTAMP '2025-09-01' + (18 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (19, 278, 8, 4867.1, TIMESTAMP '2025-09-01' + (19 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (20, 143, 172, 7028.94, TIMESTAMP '2025-09-01' + (20 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (21, 260, 97, 8286.18, TIMESTAMP '2025-09-01' + (21 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (22, 40, 2, 5828.59, TIMESTAMP '2025-09-01' + (22 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (23, 250, 128, 7770.94, TIMESTAMP '2025-09-01' + (23 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (24, 87, 97, 5937.92, TIMESTAMP '2025-09-01' + (24 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (25, 28, 97, 8631.48, TIMESTAMP '2025-09-01' + (25 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (26, 172, 79, 6549.06, TIMESTAMP '2025-09-01' + (26 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (27, 306, 2, 7171.17, TIMESTAMP '2025-09-01' + (27 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (28, 277, 172, 1908.61, TIMESTAMP '2025-09-01' + (28 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (29, 2, 8, 8368.71, TIMESTAMP '2025-09-01' + (29 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (30, 302, 172, 5810.63, TIMESTAMP '2025-09-01' + (30 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (31, 29, 30, 7512.51, TIMESTAMP '2025-09-01' + (31 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (32, 272, 20, 5531.08, TIMESTAMP '2025-09-01' + (32 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (33, 83, 24, 2527.64, TIMESTAMP '2025-09-01' + (33 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (34, 249, 164, 3131.76, TIMESTAMP '2025-09-01' + (34 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (35, 39, 79, 6412.96, TIMESTAMP '2025-09-01' + (35 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (36, 134, 157, 3716.46, TIMESTAMP '2025-09-01' + (36 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (37, 63, 214, 255.65, TIMESTAMP '2025-09-01' + (37 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (38, 33, 24, 1427.32, TIMESTAMP '2025-09-01' + (38 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (39, 293, 128, 1976.98, TIMESTAMP '2025-09-01' + (39 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (40, 273, 8, 8900.89, TIMESTAMP '2025-09-01' + (40 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (41, 317, 172, 2414.7, TIMESTAMP '2025-09-01' + (41 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (42, 179, 8, 6135.34, TIMESTAMP '2025-09-01' + (42 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (43, 212, 24, 287.92, TIMESTAMP '2025-09-01' + (43 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (44, 268, 8, 7296.9, TIMESTAMP '2025-09-01' + (44 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (45, 310, 128, 1673.57, TIMESTAMP '2025-09-01' + (45 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (46, 200, 12, 4713.11, TIMESTAMP '2025-09-01' + (46 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (47, 239, 24, 1881.17, TIMESTAMP '2025-09-01' + (47 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (48, 166, 184, 4708.85, TIMESTAMP '2025-09-01' + (48 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (49, 240, 12, 8326.89, TIMESTAMP '2025-09-01' + (49 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (50, 49, 8, 3007.46, TIMESTAMP '2025-09-01' + (50 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (51, 296, 7, 8837.44, TIMESTAMP '2025-09-01' + (51 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (52, 290, 141, 3517.32, TIMESTAMP '2025-09-01' + (52 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (53, 320, 172, 5505.9, TIMESTAMP '2025-09-01' + (53 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (54, 263, 157, 654.29, TIMESTAMP '2025-09-01' + (54 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (55, 26, 162, 4593.93, TIMESTAMP '2025-09-01' + (55 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (56, 176, 8, 8471.71, TIMESTAMP '2025-09-01' + (56 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (57, 32, 141, 8541.6, TIMESTAMP '2025-09-01' + (57 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (58, 11, 214, 2884.08, TIMESTAMP '2025-09-01' + (58 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (59, 261, 2, 918.92, TIMESTAMP '2025-09-01' + (59 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (60, 311, 2, 6430.22, TIMESTAMP '2025-09-01' + (60 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (61, 215, 97, 6605.33, TIMESTAMP '2025-09-01' + (61 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (62, 309, 151, 3196.35, TIMESTAMP '2025-09-01' + (62 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (63, 41, 24, 1485.5, TIMESTAMP '2025-09-01' + (63 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (64, 56, 79, 8596.14, TIMESTAMP '2025-09-01' + (64 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (65, 6, 158, 346.33, TIMESTAMP '2025-09-01' + (65 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (66, 46, 24, 4029.02, TIMESTAMP '2025-09-01' + (66 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (67, 149, 128, 4720.12, TIMESTAMP '2025-09-01' + (67 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (68, 107, 30, 5686.87, TIMESTAMP '2025-09-01' + (68 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (69, 270, 8, 4041.23, TIMESTAMP '2025-09-01' + (69 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (70, 226, 158, 5439.83, TIMESTAMP '2025-09-01' + (70 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (71, 191, 128, 3837.44, TIMESTAMP '2025-09-01' + (71 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (72, 38, 172, 7819.45, TIMESTAMP '2025-09-01' + (72 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (73, 70, 8, 2662.34, TIMESTAMP '2025-09-01' + (73 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (74, 141, 30, 385.59, TIMESTAMP '2025-09-01' + (74 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (75, 98, 79, 6446.72, TIMESTAMP '2025-09-01' + (75 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (76, 287, 141, 2605.84, TIMESTAMP '2025-09-01' + (76 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (77, 45, 214, 4235.92, TIMESTAMP '2025-09-01' + (77 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (78, 20, 184, 6831.07, TIMESTAMP '2025-09-01' + (78 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (79, 85, 184, 4999.19, TIMESTAMP '2025-09-01' + (79 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (80, 181, 30, 2027.38, TIMESTAMP '2025-09-01' + (80 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (81, 100, 7, 2795.06, TIMESTAMP '2025-09-01' + (81 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (82, 202, 151, 5058.84, TIMESTAMP '2025-09-01' + (82 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (83, 203, 158, 5496.44, TIMESTAMP '2025-09-01' + (83 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (84, 221, 141, 4312.98, TIMESTAMP '2025-09-01' + (84 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (85, 170, 157, 4422.82, TIMESTAMP '2025-09-01' + (85 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (86, 51, 97, 6200.06, TIMESTAMP '2025-09-01' + (86 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (87, 136, 158, 4674.38, TIMESTAMP '2025-09-01' + (87 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (88, 61, 97, 3734.2, TIMESTAMP '2025-09-01' + (88 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (89, 121, 214, 7012.75, TIMESTAMP '2025-09-01' + (89 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (90, 198, 97, 8740.39, TIMESTAMP '2025-09-01' + (90 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (91, 197, 162, 8100.35, TIMESTAMP '2025-09-01' + (91 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (92, 14, 7, 4338.36, TIMESTAMP '2025-09-01' + (92 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (93, 7, 8, 7241.75, TIMESTAMP '2025-09-01' + (93 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (94, 48, 7, 93.91, TIMESTAMP '2025-09-01' + (94 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (95, 168, 7, 2206.01, TIMESTAMP '2025-09-01' + (95 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (96, 257, 164, 8493.21, TIMESTAMP '2025-09-01' + (96 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (97, 303, 141, 7745.77, TIMESTAMP '2025-09-01' + (97 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (98, 266, 158, 5720.04, TIMESTAMP '2025-09-01' + (98 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (99, 180, 151, 4433.19, TIMESTAMP '2025-09-01' + (99 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (100, 71, 214, 6631.71, TIMESTAMP '2025-09-01' + (100 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (101, 189, 214, 2060.64, TIMESTAMP '2025-09-01' + (101 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (102, 219, 214, 419.49, TIMESTAMP '2025-09-01' + (102 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (103, 165, 2, 7778.32, TIMESTAMP '2025-09-01' + (103 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (104, 9, 97, 4625.84, TIMESTAMP '2025-09-01' + (104 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (105, 86, 20, 3099.38, TIMESTAMP '2025-09-01' + (105 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (106, 127, 128, 1431.69, TIMESTAMP '2025-09-01' + (106 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (107, 34, 7, 5628.92, TIMESTAMP '2025-09-01' + (107 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (108, 81, 7, 304.33, TIMESTAMP '2025-09-01' + (108 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (109, 105, 2, 8095.26, TIMESTAMP '2025-09-01' + (109 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (110, 31, 12, 2767.86, TIMESTAMP '2025-09-01' + (110 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (111, 73, 8, 6922.65, TIMESTAMP '2025-09-01' + (111 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (112, 132, 114, 2447.79, TIMESTAMP '2025-09-01' + (112 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (113, 23, 214, 4283.2, TIMESTAMP '2025-09-01' + (113 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (114, 292, 157, 7792.02, TIMESTAMP '2025-09-01' + (114 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (115, 155, 214, 7558.7, TIMESTAMP '2025-09-01' + (115 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (116, 10, 8, 5042.65, TIMESTAMP '2025-09-01' + (116 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (117, 157, 157, 7536.83, TIMESTAMP '2025-09-01' + (117 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (118, 243, 157, 2093.24, TIMESTAMP '2025-09-01' + (118 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (119, 208, 114, 5332.37, TIMESTAMP '2025-09-01' + (119 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (120, 24, 172, 805.68, TIMESTAMP '2025-09-01' + (120 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (121, 313, 12, 5442.44, TIMESTAMP '2025-09-01' + (121 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (122, 286, 30, 2071.17, TIMESTAMP '2025-09-01' + (122 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (123, 238, 214, 865.25, TIMESTAMP '2025-09-01' + (123 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (124, 133, 24, 3641.14, TIMESTAMP '2025-09-01' + (124 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (125, 300, 172, 8020.08, TIMESTAMP '2025-09-01' + (125 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (126, 113, 157, 1430.32, TIMESTAMP '2025-09-01' + (126 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (127, 8, 172, 8297.51, TIMESTAMP '2025-09-01' + (127 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (128, 135, 12, 7633.84, TIMESTAMP '2025-09-01' + (128 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (129, 201, 162, 4419.13, TIMESTAMP '2025-09-01' + (129 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (130, 22, 184, 6223.32, TIMESTAMP '2025-09-01' + (130 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (131, 43, 214, 3479.51, TIMESTAMP '2025-09-01' + (131 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (132, 146, 164, 8844.15, TIMESTAMP '2025-09-01' + (132 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (133, 182, 2, 4217.48, TIMESTAMP '2025-09-01' + (133 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (134, 297, 157, 1151.96, TIMESTAMP '2025-09-01' + (134 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (135, 186, 151, 6822.98, TIMESTAMP '2025-09-01' + (135 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (136, 220, 8, 3974.78, TIMESTAMP '2025-09-01' + (136 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (137, 183, 214, 8106.18, TIMESTAMP '2025-09-01' + (137 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (138, 258, 114, 6137.35, TIMESTAMP '2025-09-01' + (138 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (139, 37, 158, 5851.67, TIMESTAMP '2025-09-01' + (139 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (140, 103, 172, 4950.04, TIMESTAMP '2025-09-01' + (140 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (141, 205, 2, 755.51, TIMESTAMP '2025-09-01' + (141 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (142, 108, 97, 4346.11, TIMESTAMP '2025-09-01' + (142 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (143, 122, 128, 2958.77, TIMESTAMP '2025-09-01' + (143 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (144, 152, 20, 8896.17, TIMESTAMP '2025-09-01' + (144 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (145, 162, 151, 5566.87, TIMESTAMP '2025-09-01' + (145 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (146, 147, 172, 8490.65, TIMESTAMP '2025-09-01' + (146 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (147, 68, 162, 8813.05, TIMESTAMP '2025-09-01' + (147 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (148, 64, 214, 5072.55, TIMESTAMP '2025-09-01' + (148 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (149, 169, 24, 1182.05, TIMESTAMP '2025-09-01' + (149 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (150, 315, 7, 2076.55, TIMESTAMP '2025-09-01' + (150 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (151, 3, 141, 3648.62, TIMESTAMP '2025-09-01' + (151 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (152, 160, 20, 6546.72, TIMESTAMP '2025-09-01' + (152 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (153, 187, 2, 7828.34, TIMESTAMP '2025-09-01' + (153 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (154, 117, 184, 4295.71, TIMESTAMP '2025-09-01' + (154 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (155, 177, 20, 8669.76, TIMESTAMP '2025-09-01' + (155 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (156, 299, 141, 2153.31, TIMESTAMP '2025-09-01' + (156 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (157, 79, 172, 3487.75, TIMESTAMP '2025-09-01' + (157 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (158, 57, 151, 590.81, TIMESTAMP '2025-09-01' + (158 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (159, 118, 79, 4694.57, TIMESTAMP '2025-09-01' + (159 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (160, 173, 97, 4984.21, TIMESTAMP '2025-09-01' + (160 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (161, 312, 7, 1025.33, TIMESTAMP '2025-09-01' + (161 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (162, 199, 8, 6665.24, TIMESTAMP '2025-09-01' + (162 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (163, 204, 151, 6046.69, TIMESTAMP '2025-09-01' + (163 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (164, 252, 128, 4480.05, TIMESTAMP '2025-09-01' + (164 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (165, 82, 2, 7090.11, TIMESTAMP '2025-09-01' + (165 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (166, 229, 214, 7279.37, TIMESTAMP '2025-09-01' + (166 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (167, 101, 184, 4873.88, TIMESTAMP '2025-09-01' + (167 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (168, 193, 7, 5479.15, TIMESTAMP '2025-09-01' + (168 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (169, 279, 8, 3161.33, TIMESTAMP '2025-09-01' + (169 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (170, 301, 30, 1398.59, TIMESTAMP '2025-09-01' + (170 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (171, 30, 114, 278.96, TIMESTAMP '2025-09-01' + (171 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (172, 115, 128, 7872.1, TIMESTAMP '2025-09-01' + (172 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (173, 294, 8, 8977.63, TIMESTAMP '2025-09-01' + (173 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (174, 242, 158, 4482.64, TIMESTAMP '2025-09-01' + (174 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (175, 96, 114, 3704.53, TIMESTAMP '2025-09-01' + (175 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (176, 305, 97, 4223.03, TIMESTAMP '2025-09-01' + (176 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (177, 241, 184, 5739.44, TIMESTAMP '2025-09-01' + (177 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (178, 285, 97, 4648.86, TIMESTAMP '2025-09-01' + (178 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (179, 16, 24, 4072.08, TIMESTAMP '2025-09-01' + (179 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (180, 171, 8, 8974.86, TIMESTAMP '2025-09-01' + (180 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (181, 207, 24, 7331.58, TIMESTAMP '2025-09-01' + (181 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (182, 235, 158, 4969.81, TIMESTAMP '2025-09-01' + (182 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (183, 248, 8, 5917.43, TIMESTAMP '2025-09-01' + (183 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (184, 230, 20, 3638.21, TIMESTAMP '2025-09-01' + (184 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (185, 184, 184, 4263.99, TIMESTAMP '2025-09-01' + (185 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (186, 213, 157, 4836.17, TIMESTAMP '2025-09-01' + (186 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (187, 75, 172, 6509.02, TIMESTAMP '2025-09-01' + (187 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (188, 222, 158, 196.33, TIMESTAMP '2025-09-01' + (188 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (189, 137, 20, 3007.49, TIMESTAMP '2025-09-01' + (189 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (190, 244, 2, 2218.47, TIMESTAMP '2025-09-01' + (190 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (191, 148, 172, 2819.56, TIMESTAMP '2025-09-01' + (191 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (192, 69, 20, 3398.61, TIMESTAMP '2025-09-01' + (192 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (193, 289, 114, 2023.94, TIMESTAMP '2025-09-01' + (193 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (194, 288, 20, 7493.53, TIMESTAMP '2025-09-01' + (194 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (195, 21, 30, 2855.31, TIMESTAMP '2025-09-01' + (195 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (196, 144, 24, 2528.34, TIMESTAMP '2025-09-01' + (196 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (197, 94, 8, 1466.73, TIMESTAMP '2025-09-01' + (197 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (198, 111, 158, 7990.37, TIMESTAMP '2025-09-01' + (198 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (199, 153, 7, 5984.31, TIMESTAMP '2025-09-01' + (199 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (200, 227, 30, 1143.39, TIMESTAMP '2025-09-01' + (200 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (201, 130, 24, 2409.43, TIMESTAMP '2025-09-01' + (201 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (202, 109, 24, 1579.42, TIMESTAMP '2025-09-01' + (202 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (203, 158, 20, 2499.03, TIMESTAMP '2025-09-01' + (203 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (204, 36, 172, 1799.67, TIMESTAMP '2025-09-01' + (204 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (205, 223, 158, 354.67, TIMESTAMP '2025-09-01' + (205 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (206, 196, 20, 1590.49, TIMESTAMP '2025-09-01' + (206 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (207, 102, 158, 989.05, TIMESTAMP '2025-09-01' + (207 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (208, 44, 97, 2407.82, TIMESTAMP '2025-09-01' + (208 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (209, 232, 2, 4746.26, TIMESTAMP '2025-09-01' + (209 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (210, 185, 158, 5294.79, TIMESTAMP '2025-09-01' + (210 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (211, 195, 128, 6447.52, TIMESTAMP '2025-09-01' + (211 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (212, 42, 141, 2491.62, TIMESTAMP '2025-09-01' + (212 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (213, 119, 164, 7346.76, TIMESTAMP '2025-09-01' + (213 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (214, 120, 97, 788.82, TIMESTAMP '2025-09-01' + (214 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (215, 17, 162, 4088.51, TIMESTAMP '2025-09-01' + (215 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (216, 209, 214, 5101.18, TIMESTAMP '2025-09-01' + (216 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (217, 246, 172, 2170.13, TIMESTAMP '2025-09-01' + (217 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (218, 126, 79, 3716.81, TIMESTAMP '2025-09-01' + (218 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (219, 233, 157, 2335.38, TIMESTAMP '2025-09-01' + (219 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (220, 67, 114, 5489.68, TIMESTAMP '2025-09-01' + (220 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (221, 92, 128, 3264.02, TIMESTAMP '2025-09-01' + (221 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (222, 282, 8, 7637.15, TIMESTAMP '2025-09-01' + (222 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (223, 156, 20, 244.88, TIMESTAMP '2025-09-01' + (223 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (224, 66, 157, 6442.24, TIMESTAMP '2025-09-01' + (224 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (225, 78, 114, 3851.69, TIMESTAMP '2025-09-01' + (225 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (226, 254, 172, 3796.73, TIMESTAMP '2025-09-01' + (226 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (227, 274, 157, 7815.29, TIMESTAMP '2025-09-01' + (227 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (228, 52, 30, 1031.76, TIMESTAMP '2025-09-01' + (228 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (229, 190, 2, 1468.69, TIMESTAMP '2025-09-01' + (229 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (230, 19, 97, 449.7, TIMESTAMP '2025-09-01' + (230 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (231, 308, 2, 4004.04, TIMESTAMP '2025-09-01' + (231 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (232, 145, 24, 5024.1, TIMESTAMP '2025-09-01' + (232 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (233, 314, 97, 6995.4, TIMESTAMP '2025-09-01' + (233 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (234, 164, 97, 3089.5, TIMESTAMP '2025-09-01' + (234 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (235, 276, 20, 5433.89, TIMESTAMP '2025-09-01' + (235 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (236, 93, 184, 7312.37, TIMESTAMP '2025-09-01' + (236 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (237, 62, 20, 8690.62, TIMESTAMP '2025-09-01' + (237 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (238, 106, 164, 3247.15, TIMESTAMP '2025-09-01' + (238 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (239, 13, 157, 4103.64, TIMESTAMP '2025-09-01' + (239 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (240, 159, 172, 2003.73, TIMESTAMP '2025-09-01' + (240 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (241, 58, 30, 5689.27, TIMESTAMP '2025-09-01' + (241 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (242, 97, 128, 2726.37, TIMESTAMP '2025-09-01' + (242 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (243, 298, 20, 4667.55, TIMESTAMP '2025-09-01' + (243 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (244, 154, 7, 5479.13, TIMESTAMP '2025-09-01' + (244 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (245, 304, 20, 825.03, TIMESTAMP '2025-09-01' + (245 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (246, 129, 164, 7529.03, TIMESTAMP '2025-09-01' + (246 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (247, 4, 30, 4542.0, TIMESTAMP '2025-09-01' + (247 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (248, 77, 214, 3218.66, TIMESTAMP '2025-09-01' + (248 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (249, 214, 172, 6752.93, TIMESTAMP '2025-09-01' + (249 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (250, 255, 30, 8486.25, TIMESTAMP '2025-09-01' + (250 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (251, 251, 184, 7841.61, TIMESTAMP '2025-09-01' + (251 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (252, 5, 97, 1862.66, TIMESTAMP '2025-09-01' + (252 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (253, 318, 214, 2831.44, TIMESTAMP '2025-09-01' + (253 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (254, 265, 172, 4026.57, TIMESTAMP '2025-09-01' + (254 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (255, 192, 30, 1922.17, TIMESTAMP '2025-09-01' + (255 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (256, 174, 128, 7185.97, TIMESTAMP '2025-09-01' + (256 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (257, 280, 20, 1621.86, TIMESTAMP '2025-09-01' + (257 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (258, 161, 2, 4813.83, TIMESTAMP '2025-09-01' + (258 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (259, 125, 151, 7795.5, TIMESTAMP '2025-09-01' + (259 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (260, 27, 24, 4704.28, TIMESTAMP '2025-09-01' + (260 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (261, 307, 172, 234.3, TIMESTAMP '2025-09-01' + (261 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (262, 259, 158, 6731.36, TIMESTAMP '2025-09-01' + (262 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (263, 236, 162, 4229.44, TIMESTAMP '2025-09-01' + (263 || ' hours')::interval);
INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES (264, 319, 8, 4771.74, TIMESTAMP '2025-09-01' + (264 || ' hours')::interval);
SELECT setval('purchases_purchase_id_seq', (SELECT MAX(purchase_id) FROM purchases));

-- #####################################################################
-- ##  ΜΕΡΟΣ Γ: ΕΡΩΤΗΜΑΤΑ (Ερώτημα 2, queries α-ε)
-- #####################################################################
-- =====================================================================
--  Ερώτημα 2 -- Ερωτήματα (queries)
-- =====================================================================

SELECT c.name        AS customer_name,
       c.total_spent AS total_spent
FROM customers c
WHERE c.total_spent > 50000
  AND NOT EXISTS (
        SELECT g.genre_id
        FROM genres g
        WHERE g.name ILIKE '%manga%'
        EXCEPT
        SELECT cgp.genre_id
        FROM customer_genre_preferences cgp
        WHERE cgp.customer_id = c.customer_id
      )
ORDER BY c.total_spent DESC;

SELECT artist_avg.artist_name,
       artist_avg.art_type,
       ROUND(artist_avg.avg_price_artist, 2) AS avg_price_artist,
       ROUND(gallery_avg.avg_price_type, 2)  AS avg_price_gallery_same_type
FROM (
        SELECT ar.artist_id,
               ar.name      AS artist_name,
               aw.art_type  AS art_type,
               AVG(aw.price) AS avg_price_artist
        FROM artworks aw
        JOIN artists  ar ON ar.artist_id = aw.artist_id
        GROUP BY ar.artist_id, ar.name, aw.art_type
     ) AS artist_avg
JOIN (
        SELECT art_type, AVG(price) AS avg_price_type
        FROM artworks
        GROUP BY art_type
     ) AS gallery_avg
  ON gallery_avg.art_type = artist_avg.art_type
WHERE artist_avg.avg_price_artist > gallery_avg.avg_price_type
ORDER BY artist_avg.art_type, avg_price_artist DESC;

SELECT DISTINCT g.name AS genre_name
FROM genres g
JOIN artists ar ON ar.art_style = g.name
WHERE NOT EXISTS (
        SELECT 1 FROM artwork_genres ag WHERE ag.genre_id = g.genre_id
      )
  AND (
        SELECT COUNT(*) FROM customer_artist_preferences cap
        WHERE cap.artist_id = ar.artist_id
      ) > 10
ORDER BY g.name;

SELECT ar.name                            AS artist_name,
       COUNT(DISTINCT aw.art_type)        AS distinct_art_types
FROM artists  ar
JOIN artworks aw ON aw.artist_id = ar.artist_id
WHERE EXISTS (
        SELECT 1
        FROM artworks       aw2
        JOIN artwork_genres ag  ON ag.artwork_id = aw2.artwork_id
        JOIN genres         g   ON g.genre_id   = ag.genre_id
        WHERE aw2.artist_id = ar.artist_id
          AND g.name ILIKE '%manga%'
      )
GROUP BY ar.artist_id, ar.name
HAVING COUNT(DISTINCT aw.art_type) >= 3
ORDER BY ar.name;

WITH ranked_customers AS (
        SELECT customer_id,
               name,
               total_spent,
               PERCENT_RANK() OVER (ORDER BY total_spent DESC) AS spend_percentile
        FROM customers
     )
SELECT rc.name        AS customer_name,
       rc.total_spent AS total_spent,
       (SELECT COUNT(*)
          FROM customer_genre_preferences cgp
         WHERE cgp.customer_id = rc.customer_id) AS liked_genre_groups_count
FROM ranked_customers rc
WHERE rc.spend_percentile <= 0.05
  AND NOT EXISTS (
        SELECT 1 FROM customer_artist_preferences cap
        WHERE cap.customer_id = rc.customer_id
      )
ORDER BY rc.total_spent DESC;

-- #####################################################################
-- ##  ΜΕΡΟΣ Δ: TRIGGERS & CURSORS (Ερώτημα 3 -- 3.1 & 3.2)
-- #####################################################################
-- =====================================================================
--  Ερώτημα 3 -- Υλοποίηση triggers & cursors
-- =====================================================================

SELECT customer_id, name, total_spent, is_sponsor
FROM customers
WHERE is_sponsor = TRUE
ORDER BY total_spent DESC;


SELECT * FROM sponsors ORDER BY awarded_at;


DO $$
DECLARE
    v_customer_id INTEGER;
    v_old_total   NUMERIC(12,2);
    v_new_total   NUMERIC(12,2);
    v_artwork_id  INTEGER;
    v_price       NUMERIC(10,2);
BEGIN
    SELECT customer_id, total_spent INTO v_customer_id, v_old_total
      FROM customers ORDER BY total_spent DESC LIMIT 1;

    SELECT artwork_id, price INTO v_artwork_id, v_price
      FROM artworks
     WHERE artwork_id NOT IN (SELECT artwork_id FROM purchases)
     ORDER BY artwork_id LIMIT 1;

    INSERT INTO purchases (artwork_id, customer_id, purchase_price)
    VALUES (v_artwork_id, v_customer_id, v_price);

    SELECT total_spent INTO v_new_total FROM customers WHERE customer_id = v_customer_id;

    RAISE NOTICE 'Πελάτης %: total_spent πριν = %, μετά την αγορά (μέσω trigger) = % (διαφορά = %)',
                 v_customer_id, v_old_total, v_new_total, v_new_total - v_old_total;
END $$;


CREATE OR REPLACE PROCEDURE sp_generate_auction_invitations()
LANGUAGE plpgsql
AS $$
DECLARE
    
    cust_cur CURSOR FOR
        SELECT customer_id, name
          FROM customers
         WHERE total_spent > 20000
         ORDER BY customer_id;

   
    art_cur CURSOR (p_customer_id INTEGER) FOR
        SELECT ar.artist_id, ar.name AS artist_name,
               aw.artwork_id, aw.title, aw.price
          FROM customer_artist_preferences cap
          JOIN artists   ar ON ar.artist_id = cap.artist_id
          JOIN artworks  aw ON aw.artist_id = ar.artist_id
         WHERE cap.customer_id = p_customer_id
           AND NOT EXISTS (SELECT 1 FROM purchases p WHERE p.artwork_id = aw.artwork_id)
         ORDER BY ar.name, aw.title;

    v_cust   RECORD;
    v_art    RECORD;
    v_found  INTEGER;
    v_message TEXT;
BEGIN
    -- Καθαρίζουμε τυχόν προσκλήσεις από προηγούμενη εκτέλεση της ρουτίνας
    DELETE FROM auction_invitations;

    OPEN cust_cur;
    LOOP
        FETCH cust_cur INTO v_cust;
        EXIT WHEN NOT FOUND;

        v_found := 0;

        OPEN art_cur(v_cust.customer_id);
        LOOP
            FETCH art_cur INTO v_art;
            EXIT WHEN NOT FOUND;

            v_message := format(
                'Αγαπητέ %s, ο καλλιτέχνης %s που αγαπάτε έχει ένα διαθέσιμο έργο με τίτλο «%s» στην τιμή των %s €.',
                v_cust.name, v_art.artist_name, v_art.title, to_char(v_art.price, 'FM999G999G990D00'));

            INSERT INTO auction_invitations
                  (customer_name, artist_name, artwork_title, artwork_price, message)
            VALUES (v_cust.name, v_art.artist_name, v_art.title, v_art.price, v_message);

            v_found := v_found + 1;

            -- Μόλις φτάσουμε τα 3 προτεινόμενα έργα, σταματάμε για τον πελάτη αυτό
            EXIT WHEN v_found >= 3;
        END LOOP;
        CLOSE art_cur;

    END LOOP;
    CLOSE cust_cur;

    RAISE NOTICE 'Η δημιουργία προσκλήσεων ολοκληρώθηκε. Καταχωρήθηκαν % προσκλήσεις.',
                 (SELECT count(*) FROM auction_invitations);
END;
$$;

COMMENT ON PROCEDURE sp_generate_auction_invitations IS
  'Ερώτημα 3.2: διατρέχει με cursor τους πελάτες με δαπάνες > 20.000 €, βρίσκει '
  'διαθέσιμα έργα των αγαπημένων τους καλλιτεχνών (έως 3 ανά πελάτη) και αποθηκεύει '
  'προσωποποιημένα μηνύματα πρόσκλησης δημοπρασίας στον πίνακα auction_invitations.';

-- Εκτέλεση της ρουτίνας (παράγει τις προσκλήσεις):
CALL sp_generate_auction_invitations();

-- Προβολή των αποτελεσμάτων:
SELECT invitation_id, customer_name, artist_name, artwork_title, artwork_price
  FROM auction_invitations
 ORDER BY customer_name, invitation_id;
