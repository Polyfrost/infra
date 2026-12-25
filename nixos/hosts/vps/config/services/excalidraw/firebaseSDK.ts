// Replaces excalidraw-app/data/firebaseSDK.ts: the parts of the Firebase SDK the app uses, on top of plain
// GET and PUT requests to /storage. Everything stored is already encrypted by the app
const IV_LENGTH = 12;

type Scene = { iv: Bytes; ciphertext: Bytes };

const put = async (path: string, body: BodyInit) => {
  const response = await fetch(`/storage/${path.replace(/^\//, "")}`, {
    method: "PUT",
    body,
  });
  if (!response.ok) {
    throw new Error(`Couldn't save to storage (${response.status})`);
  }
};

export class Bytes {
  private constructor(private readonly bytes: Uint8Array) {}
  static fromUint8Array(bytes: Uint8Array) {
    return new Bytes(bytes);
  }
  toUint8Array() {
    return this.bytes;
  }
}

export const initializeApp = (_config: unknown) => ({});
export const getFirestore = (_app: unknown) => ({});
export const getStorage = (_app: unknown) => ({});

export const doc = (_db: unknown, collection: string, id: string) =>
  `${collection}/${id}`;
export const ref = (_storage: unknown, path: string) => path;

export const getDoc = async (path: string) => {
  const response = await fetch(`/storage/${path}`, { cache: "no-store" });
  // Any other failure must not look like an empty room, which would then be saved over the stored one
  if (!response.ok && response.status !== 404) {
    throw new Error(`Couldn't load from storage (${response.status})`);
  }
  const stored = response.ok
    ? new Uint8Array(await response.arrayBuffer())
    : null;
  return {
    exists: () => stored !== null,
    data: (): unknown =>
      stored && {
        iv: Bytes.fromUint8Array(stored.slice(0, IV_LENGTH)),
        ciphertext: Bytes.fromUint8Array(stored.slice(IV_LENGTH)),
      },
  };
};

// shortcut: not atomic, so of two simultaneous saves the last one wins until the next save of the room merges
// them again. Needs a real database if rooms ever lose changes
export const runTransaction = async <T>(
  _db: unknown,
  update: (transaction: {
    get: typeof getDoc;
    set: (path: string, scene: Scene) => void;
    update: (path: string, scene: Scene) => void;
  }) => Promise<T>,
) => {
  let write: { path: string; scene: Scene } | undefined;
  const set = (path: string, scene: Scene) => {
    write = { path, scene };
  };
  const result = await update({ get: getDoc, set, update: set });
  if (write) {
    const { path, scene } = write;
    await put(
      path,
      new Blob([
        scene.iv.toUint8Array(),
        scene.ciphertext.toUint8Array(),
      ] as BlobPart[]),
    );
  }
  return result;
};

export const uploadBytes = (
  path: string,
  data: Blob | Uint8Array,
  _metadata?: unknown,
) => put(path, data as BodyInit);
