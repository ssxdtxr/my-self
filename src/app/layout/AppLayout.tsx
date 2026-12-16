import { Outlet } from '@tanstack/react-router';
import { TabBar } from './TabBar';

export function AppLayout() {
  return (
    <>
      <Outlet />
      <TabBar />
    </>
  );
}
