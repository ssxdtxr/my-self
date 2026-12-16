import { IconSearch } from '@/shared/ui/quest-icons';
import { Placeholder } from './Placeholder';

export function NotFoundPage() {
  return (
    <Placeholder title="Такой страницы нет" icon={IconSearch}>
      Похоже, ссылка устарела. Вернись на главную — там весь твой прогресс.
    </Placeholder>
  );
}
