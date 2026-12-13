// The variables .env must define (see .env.example).
declare module "bun" {
  interface Env {
    DATABASE_URL: string;
    REDIS_URL: string;
    START_DATE: string;
  }
}
