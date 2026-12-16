import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { IconsGallery } from '@/pages/icons-gallery';
import './styles/global.css';

const root = document.getElementById('root');
if (!root) throw new Error('Missing gallery root');

createRoot(root).render(
  <StrictMode>
    <IconsGallery />
  </StrictMode>,
);
