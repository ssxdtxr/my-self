import { HomePage } from '@/pages/home';
import { createApi } from '@/shared/api';
import { MockPanel } from './dev/MockPanel';
import { AppProviders } from './data/AppProviders';

const api = createApi();

export function App() {
  return (
    <AppProviders api={api}>
      <HomePage />
      {import.meta.env.DEV && <MockPanel />}
    </AppProviders>
  );
}
