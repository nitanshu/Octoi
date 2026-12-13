import { createRequire } from "node:module";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const supportDir = path.dirname(fileURLToPath(import.meta.url));
const frontendRoot = process.env.OCTOI_FRONTEND_ROOT || path.resolve(supportDir, "../../../octoi-frontend");
const apiBaseUrl = process.env.OCTOI_TEST_API_URL || "http://127.0.0.1:3000";

const requireFromFrontend = createRequire(path.join(frontendRoot, "package.json"));
const { defineConfig } = await import(pathToFileURL(requireFromFrontend.resolve("vite")).href);
const { default: react } = await import(pathToFileURL(requireFromFrontend.resolve("@vitejs/plugin-react")).href);

export default defineConfig({
  root: frontendRoot,
  plugins: [react()],
  define: {
    "import.meta.env.VITE_API_BASE_URL": JSON.stringify(apiBaseUrl),
    "import.meta.env.VITE_CLERK_PUBLISHABLE_KEY": JSON.stringify("pk_test_capybara"),
  },
  resolve: {
    alias: {
      "@clerk/react": path.resolve(supportDir, "clerk_react_stub.tsx"),
      react: path.dirname(requireFromFrontend.resolve("react/package.json")),
      "react-dom": path.dirname(requireFromFrontend.resolve("react-dom/package.json")),
    },
  },
  server: {
    host: "127.0.0.1",
    fs: {
      allow: [frontendRoot, supportDir],
    },
  },
});
