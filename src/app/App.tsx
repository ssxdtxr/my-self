import { RouterProvider } from '@tanstack/react-router';
import { createApi } from '@/shared/api';
import { AppProviders } from './data/AppProviders';
import { MockPanel } from './dev/MockPanel';
import { createAppRouter } from './router';

const api = createApi();
const router = createAppRouter();

export function App() {
  return (
    <AppProviders api={api}>
      <RouterProvider router={router} />
      {import.meta.env.DEV && <MockPanel />}
    </AppProviders>
  );
}
