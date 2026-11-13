import { Router } from 'express';
import { home } from './home.controller';

export const homeRoutes = Router();

homeRoutes.get('/home', home);
