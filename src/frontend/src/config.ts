interface AppConfig {
  apiUrl: string;
  "gallery-dl"?: Record<string, unknown>;
}

const defaultConfig: AppConfig = {
  apiUrl: import.meta.env.VITE_API_URL ?? "",
};

let config: AppConfig = defaultConfig;

export const loadConfig = async (): Promise<AppConfig> => {
  try {
    const res = await fetch("/config.json");
    if (!res.ok) {
      throw new Error(`Response failed ${res.status} ${res.statusText}`);
    }
    config = { ...defaultConfig, ...(await res.json()) };
  } catch (error) {
    console.error("Failed to load config, using defaults", error);
  }
  return config;
};

export const apiUrl = (): string => config.apiUrl;

export const galleryDlConfig = (): Record<string, unknown> =>
  config["gallery-dl"] ?? {};
