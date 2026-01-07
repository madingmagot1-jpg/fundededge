require('dotenv').config();
const express = require('express');
const session = require('express-session');
const axios = require('axios');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.set('view engine', 'ejs');
app.use(express.static('public'));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(session({
    secret: process.env.SESSION_SECRET || 'secret',
    resave: false,
    saveUninitialized: true
}));

// Whop Config
const WHOP_CLIENT_ID = process.env.WHOP_CLIENT_ID;
const WHOP_CLIENT_SECRET = process.env.WHOP_CLIENT_SECRET;
const WHOP_REDIRECT_URI = process.env.WHOP_REDIRECT_URI;
// Plan IDs from .env (comma separated)
const PLAN_IDS = process.env.WHOP_PLAN_IDS ? process.env.WHOP_PLAN_IDS.split(',') : [];

// Routes

// Landing Page
app.get('/', (req, res) => {
    if (req.session.user) {
        return res.redirect('/dashboard');
    }
    res.render('index');
});

// OAuth Login
app.get('/auth/login', (req, res) => {
    const authUrl = `https://whop.com/oauth?client_id=${WHOP_CLIENT_ID}&redirect_uri=${WHOP_REDIRECT_URI}`;
    res.redirect(authUrl);
});

// OAuth Callback
app.get('/auth/callback', async (req, res) => {
    const { code } = req.query;
    
    if (!code) {
        return res.status(400).send('No code provided');
    }

    try {
        // Exchange code for token
        const tokenResponse = await axios.post('https://api.whop.com/api/v2/oauth/token', {
            code,
            client_id: WHOP_CLIENT_ID,
            client_secret: WHOP_CLIENT_SECRET,
            redirect_uri: WHOP_REDIRECT_URI,
            grant_type: 'authorization_code'
        });

        const accessToken = tokenResponse.data.access_token;

        // Get User Info & Passes
        // Note: The endpoint might vary. Using /me which typically returns user + passes/experiences
        const userResponse = await axios.get('https://api.whop.com/api/v2/me', {
            headers: {
                Authorization: `Bearer ${accessToken}`
            }
        });

        const userData = userResponse.data;
        
        // Check for Plan ID ownership
        // Assuming userData structure contains 'users_plans' or similar array of plan IDs or objects
        // Adjust this logic based on actual Whop API response for /me
        // For now, we will assume userData includes a list of allowed plan IDs or we check a specific endpoint
        
        // ALTERNATIVE: Check specific entitlement endpoint if /me doesn't have it
        // For this MVP, we'll assume we check against the list of plan IDs the user owns
        // Let's assume userData.access_passes contains the array of passes
        
        const userPlans = userData.access_passes || []; // Adjust property name based on real API
        const hasAccess = userPlans.some(plan => PLAN_IDS.includes(plan.id));

        if (hasAccess) {
            req.session.user = {
                id: userData.id,
                username: userData.username,
                avatar_url: userData.profile_pic_url,
                // Add mock trading stats for the session
                tradingStats: {
                    balance: 100000,
                    equity: 100000,
                    drawdown: 0
                }
            };
            res.redirect('/dashboard');
        } else {
            res.redirect('/purchase');
        }

    } catch (error) {
        console.error('OAuth Error:', error.response ? error.response.data : error.message);
        res.status(500).send('Authentication successful but failed to retrieve user data or verify pass. Check server logs.');
    }
});

// Dashboard (Protected)
app.get('/dashboard', (req, res) => {
    if (!req.session.user) {
        return res.redirect('/');
    }
    res.render('dashboard', { user: req.session.user });
});

// Purchase Access
app.get('/purchase', (req, res) => {
    res.render('purchase');
});

// Logout
app.get('/logout', (req, res) => {
    req.session.destroy();
    res.redirect('/');
});

// Mock Payout API
app.post('/api/payout', (req, res) => {
    if (!req.session.user) return res.status(401).json({ error: 'Unauthorized' });
    
    const amount = parseFloat(req.body.amount);
    if (isNaN(amount) || amount <= 0) return res.status(400).json({ error: 'Invalid amount' });

    // Deduct from mock balance
    req.session.user.tradingStats.balance -= amount;
    req.session.user.tradingStats.equity -= amount;
    // In a real app, you'd update DB here
    
    res.json({ 
        success: true, 
        newBalance: req.session.user.tradingStats.balance,
        newEquity: req.session.user.tradingStats.equity
    });
});

app.listen(PORT, () => {
    console.log(`Server running on http://localhost:${PORT}`);
});
