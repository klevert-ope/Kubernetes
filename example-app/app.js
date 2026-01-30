const http = require('http');
const os = require('os');

const PORT = process.env.PORT || 3000;
const APP_NAME = process.env.APP_NAME || 'Example Web App';
const APP_ENV = process.env.APP_ENV || 'development';

// Health check endpoint
let isReady = false;
setTimeout(() => {
    isReady = true;
    console.log('Application is ready');
}, 5000); // Simulate startup time

const server = http.createServer((req, res) => {
    // Health check endpoints
    if (req.url === '/health') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ status: 'healthy', timestamp: new Date().toISOString() }));
        return;
    }

    if (req.url === '/ready') {
        res.writeHead(isReady ? 200 : 503, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ 
            status: isReady ? 'ready' : 'not ready',
            timestamp: new Date().toISOString() 
        }));
        return;
    }

    // Main endpoint
    if (req.url === '/' || req.url === '/api') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            message: `Welcome to ${APP_NAME}`,
            environment: APP_ENV,
            hostname: os.hostname(),
            uptime: process.uptime(),
            memory: {
                used: Math.round(process.memoryUsage().heapUsed / 1024 / 1024) + ' MB',
                total: Math.round(process.memoryUsage().heapTotal / 1024 / 1024) + ' MB'
            },
            timestamp: new Date().toISOString()
        }, null, 2));
        return;
    }

    // 404 for other routes
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Not Found' }));
});

server.listen(PORT, '0.0.0.0', () => {
    console.log(`${APP_NAME} listening on port ${PORT}`);
    console.log(`Environment: ${APP_ENV}`);
    console.log(`Hostname: ${os.hostname()}`);
});

// Graceful shutdown
process.on('SIGTERM', () => {
    console.log('SIGTERM received, shutting down gracefully');
    server.close(() => {
        console.log('Server closed');
        process.exit(0);
    });
});

process.on('SIGINT', () => {
    console.log('SIGINT received, shutting down gracefully');
    server.close(() => {
        console.log('Server closed');
        process.exit(0);
    });
});
