CREATE TABLE IF NOT EXISTS comics (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  genre TEXT NOT NULL,
  price TEXT NOT NULL,
  image TEXT NOT NULL,
  is_popular INTEGER DEFAULT 0
);

INSERT INTO comics (title, genre, price, image, is_popular) VALUES
  ('One Piece', 'Petualangan', 'Rp35.000', 'https://i.pinimg.com/1200x/49/6e/a5/496ea51f94033194fd2dd53ce74b44bb.jpg', 1),
  ('Naruto', 'Action', 'Rp32.000', 'https://i.pinimg.com/1200x/43/9d/88/439d8808563f82a7be5efadcc0e5a874.jpg', 1),
  ('Demon Slayer', 'Fantasy', 'Rp38.000', 'https://i.pinimg.com/736x/3d/c9/51/3dc951374e25f99dff8b924b36994fe0.jpg', 1),
  ('Jujutsu Kaisen', 'Action', 'Rp35.000', 'https://i.pinimg.com/736x/6f/37/e0/6f37e01602834ccc23eec714d32978b1.jpg', 1),
  ('Chainsaw Man', 'Action', 'Rp40.000', 'https://i.pinimg.com/736x/93/94/c0/9394c0075ac3fbef70cfdd0bbbadfd11.jpg', 1),
  ('Spy x Family', 'Comedy', 'Rp36.000', 'https://i.pinimg.com/736x/3d/c9/51/3dc951374e25f99dff8b924b36994fe0.jpg', 0),
  ('Vinland Saga', 'Sejarah', 'Rp42.000', 'https://i.pinimg.com/1200x/49/6e/a5/496ea51f94033194fd2dd53ce74b44bb.jpg', 0);