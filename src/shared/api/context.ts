import { createContext, useContext } from 'react';
import type { QuestApi } from './types';

export const ApiContext = createContext<QuestApi | null>(null);

export function useApi(): QuestApi {
  const api = useContext(ApiContext);
  if (!api) throw new Error('useApi() needs an <ApiProvider> above it');
  return api;
}
