export type Bindings = {
  DB: D1Database;
  APP_API_TOKEN: string;
  FIREBASE_PROJECT_ID?: string;
  FIREBASE_CLIENT_EMAIL?: string;
  FIREBASE_PRIVATE_KEY?: string;
};

export type FeedRow = {
  id: number; title: string; feed_url: string; site_url: string | null;
  icon_url: string | null;
  category_id: number | null; fetch_interval_minutes: number;
};

export type ParsedEntry = {
  guid: string; title: string; url: string; summary?: string;
  author?: string; imageUrl?: string; publishedAt?: string;
};
