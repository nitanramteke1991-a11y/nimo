const PROJECT_ID = "bwi-nimo";

export function makeFirebaseTestToken(uid: string) {
  const now = Math.floor(Date.now() / 1000);
  const claims = {
    aud: PROJECT_ID,
    iss: `https://securetoken.google.com/${PROJECT_ID}`,
    sub: uid,
    exp: now + 3600,
    iat: now,
    auth_time: now
  };
  const payload = btoa(JSON.stringify(claims))
    .replace(/=/g, "")
    .replace(/\\+/g, "-")
    .replace(/\\//g, "_");
  return `e30.${payload}.signature`;
}
