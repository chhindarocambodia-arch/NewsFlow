// JWT helper using Web Crypto API (works in browser)
window.jwtHelper = {
  _pemToArrayBuffer: function(pem) {
    const b64 = pem
      .replace('-----BEGIN PRIVATE KEY-----', '')
      .replace('-----END PRIVATE KEY-----', '')
      .replace(/\n/g, '')
      .replace(/\r/g, '');
    const bytes = Uint8Array.from(atob(b64), c => c.charCodeAt(0));
    return bytes.buffer;
  },

  _base64Url: function(bytes) {
    return btoa(String.fromCharCode.apply(null, new Uint8Array(bytes)))
      .replace(/\+/g, '-')
      .replace(/\//g, '_')
      .replace(/=+$/, '');
  },

  signJwt: async function(payload, privateKeyPem) {
    const header = { alg: 'RS256', typ: 'JWT' };
    const headerB64 = this._base64Url(new TextEncoder().encode(JSON.stringify(header)));
    const payloadB64 = this._base64Url(new TextEncoder().encode(JSON.stringify(payload)));
    const message = new TextEncoder().encode(headerB64 + '.' + payloadB64);

    const keyData = this._pemToArrayBuffer(privateKeyPem);
    const key = await crypto.subtle.importKey(
      'pkcs8',
      keyData,
      { name: 'RSASSA-PKCS1-v1_5', hash: { name: 'SHA-256' } },
      false,
      ['sign']
    );

    const signature = await crypto.subtle.sign(
      { name: 'RSASSA-PKCS1-v1_5' },
      key,
      message
    );

    return headerB64 + '.' + payloadB64 + '.' + this._base64Url(signature);
  }
};
