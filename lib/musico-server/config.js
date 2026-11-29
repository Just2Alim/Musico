function requireJwtSecret(secret) {
  if (typeof secret !== 'string' || secret.length < 32) {
    throw new Error(
      'JWT_SECRET must be configured with at least 32 characters before starting the legacy server.',
    );
  }

  return secret;
}

module.exports = { requireJwtSecret };
